# frozen_string_literal: true

class CommitmentPlannerService
  def self.analyze(workspace, month = Date.current)
    new(workspace, month).analyze
  end

  def initialize(workspace, month = Date.current)
    @workspace = workspace
    @month = month
  end

  def analyze
    commitments = @workspace.financial_commitments.active.includes(:category).to_a
    cash_now = [@workspace.cash_available_now(@month).to_f, 0.0].max.round(2)
    pending_salary = @workspace.salary_pending_to_receive(@month).to_f.round(2)
    projected_cash = (cash_now + pending_salary).round(2)
    next_inst = @workspace.next_salary_installment(@month)

    total_commitments = commitments.sum(&:remaining_in_base_currency).round(2)
    coverage_today_pct = if total_commitments.positive?
                           [((cash_now / total_commitments) * 100).round(1), 100.0].min
                         else
                           100.0
                         end

    # Ordenar matemáticamente por puntaje de impacto (urgencia + interés + bola de nieve)
    scored = commitments.map do |c|
      { commitment: c, score: calculate_score(c, cash_now), remaining_base: c.remaining_in_base_currency }
    end.sort_by { |item| [-item[:score], item[:remaining_base]] }

    # Simulación de flujo de caja paso a paso
    sim_cash = cash_now
    sim_projected = projected_cash

    ranked_plan = scored.each_with_index.map do |item, idx|
      c = item[:commitment]
      rem = item[:remaining_base]

      recommendation = if sim_cash >= rem
                         sim_cash = (sim_cash - rem).round(2)
                         sim_projected = (sim_projected - rem).round(2)
                         {
                           status_key: :pay_now,
                           badge: "✅ Pagable hoy",
                           badge_class: "bg-emerald-500/20 text-emerald-400 border-emerald-500/30",
                           message: "Te alcanza con tu dinero en mano hoy sin comprometer cobros futuros."
                         }
                       elsif sim_projected >= rem && sim_cash > 1.0
                         abono = sim_cash
                         restante = (rem - abono).round(2)
                         sim_projected = (sim_projected - rem).round(2)
                         sim_cash = 0.0
                         {
                           status_key: :partial_now,
                           badge: "💡 Abonar $#{abono.to_i} hoy",
                           badge_class: "bg-amber-500/20 text-amber-300 border-amber-500/30",
                           message: "Puedes abonar $#{abono} hoy y cubrir los $#{restante} restantes cuando caiga tu próximo cobro."
                         }
                       elsif sim_projected >= rem
                         sim_projected = (sim_projected - rem).round(2)
                         {
                           status_key: :wait_payday,
                           badge: "⏳ Esperar cobro",
                           badge_class: "bg-indigo-500/20 text-indigo-300 border-indigo-500/30",
                           message: next_inst ? "Espera a tu cobro de $#{next_inst.amount.to_i} el día #{next_inst.pay_day} para pagarlo tranquilo." : "Espera tu próximo ingreso del mes."
                         }
                       else
                         {
                           status_key: :plan_later,
                           badge: "🧭 Por partes",
                           badge_class: "bg-rose-500/20 text-rose-300 border-rose-500/30",
                           message: "Supera tu flujo de este mes; abona poco a poco o divídelo para el próximo cobro."
                         }
                       end

      reason = build_math_reason(c)
      item.merge(rank: idx + 1, recommendation: recommendation, math_reason: reason)
    end

    {
      cash_now: cash_now,
      pending_salary: pending_salary,
      projected_cash: projected_cash,
      next_installment: next_inst,
      total_commitments: total_commitments,
      coverage_today_pct: coverage_today_pct,
      ranked_plan: ranked_plan,
      alert_banner: build_alert_banner(total_commitments, cash_now, pending_salary, projected_cash, next_inst)
    }
  end

  private

  def calculate_score(commitment, cash_now)
    score = 0.0

    # 1. Prioridad manual
    score += 60.0 if commitment.urgent?
    score += 30.0 if commitment.high?

    # 2. Urgencia por fecha de vencimiento
    days = commitment.days_until_due
    if days
      if days <= 0
        score += 100.0
      elsif days <= 5
        score += 70.0
      elsif days <= 14
        score += 35.0
      end
    end

    # 3. Método Avalancha (costo financiero por interés)
    score += commitment.interest_rate.to_f * 8.0

    # 4. Método Bola de Nieve (si se puede liquidar completo hoy y es pequeño)
    rem = commitment.remaining_in_base_currency
    score += 20.0 if cash_now.positive? && rem <= cash_now && rem <= (cash_now * 0.5)

    score
  end

  def build_math_reason(commitment)
    reasons = []
    days = commitment.days_until_due
    if days && days <= 0
      reasons << "Vencido / vence hoy"
    elsif days && days <= 7
      reasons << "Vence en #{days} días"
    end
    reasons << "Genera #{commitment.interest_rate}% de interés" if commitment.interest_rate.to_f.positive?
    reasons << "Prioridad #{commitment.priority}" unless commitment.normal?
    reasons.any? ? reasons.join(" • ") : "Ordenado por monto óptimo (Bola de Nieve)"
  end

  def build_alert_banner(total, cash_now, pending_salary, projected, next_inst)
    if total.zero?
      return {
        tone: :clear,
        title: "✨ ¡Cero compromisos pendientes!",
        message: "No tienes pagos pendientes registrados. Todo tu dinero disponible es libre para tus metas y ahorro."
      }
    end

    if cash_now >= total
      leftover = (cash_now - total).round(2)
      return {
        tone: :good,
        title: "🌿 ¡Te alcanza hoy mismo!",
        message: "Con lo que tienes en mano ($#{cash_now}) cubres el 100% de tus compromisos ($#{total}) y aún te quedan $#{leftover} libres."
      }
    end

    if projected >= total
      missing_today = (total - cash_now).round(2)
      next_text = next_inst ? " (próximo cobro: $#{next_inst.amount.to_i} el día #{next_inst.pay_day})" : ""
      return {
        tone: :wait,
        title: "🌱 Tranquilo: hoy faltan $#{missing_today}, pero sí te alcanzará este mes",
        message: "No te presiones intentando pagar todo hoy. Con los $#{pending_salary} que aún están por caer#{next_text}, logras cubrir tus compromisos sin quedarte en cero. Espera esa fecha y ve en el orden sugerido."
      }
    end

    gap = (total - projected).round(2)
    {
      tone: :warning,
      title: "🧭 Paso a paso: tu flujo actual no cubre todo este mes (faltan $#{gap})",
      message: "Respira, no pasa nada por no poder cubrir todo de una sola vez. Enfócate únicamente en el #1 de tu lista (el de mayor impacto matemático) y deja los demás para tu próximo ciclo de cobros sin ahogar tus gastos básicos."
    }
  end
end
