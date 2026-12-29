# frozen_string_literal: true

class NotificationFeedService
  def self.for_user(user, workspace)
    return [] unless user && workspace

    alerts = []
    today = Date.current

    # 1. Recordatorios de Compromisos de Pago (vencidos o por vencer en <= 3 días)
    workspace.financial_commitments.active.where.not(due_date: nil).each do |c|
      days = (c.due_date - today).to_i
      if days < 0
        alerts << {
          id: "commitment-overdue-#{c.id}",
          icon: "🚨",
          tone: "rose",
          title: "Compromiso vencido: #{c.title}",
          body: "Venció hace #{days.abs} día(s) (#{c.remaining_amount} #{c.currency}). Revisa tu plan.",
          url: "/commitments"
        }
      elsif days == 0
        alerts << {
          id: "commitment-today-#{c.id}",
          icon: "⏰",
          tone: "amber",
          title: "Vence HOY: #{c.title}",
          body: "Monto pendiente: #{c.remaining_amount} #{c.currency}.",
          url: "/commitments"
        }
      elsif days <= 3
        alerts << {
          id: "commitment-soon-#{c.id}",
          icon: "🤝",
          tone: "amber",
          title: "Próximo compromiso en #{days} día(s): #{c.title}",
          body: "Vence el #{c.due_date.strftime('%d/%m')} (#{c.remaining_amount} #{c.currency}).",
          url: "/commitments"
        }
      end
    end

    # 2. Recordatorios de Gastos Fijos no aplicados en el período actual
    workspace.recurring_expenses.each do |rec|
      next if rec.applied_this_period?

      if rec.weekly?
        missed = rec.missed_periods_count
        if missed > 0
          who = rec.creditor.present? ? " (#{rec.creditor})" : ""
          alerts << {
            id: "recurring-weekly-#{rec.id}-#{today.strftime('%Y%W')}",
            icon: "🗓️",
            tone: missed > 1 ? "rose" : "amber",
            title: "Deuda semanal#{who}: #{rec.description}",
            body: "Debes #{missed} semana(s) = #{rec.accumulated_debt} #{rec.currency}. Regístralo en Gastos Fijos.",
            url: "/recurring_expenses?frequency=weekly"
          }
        end
        next
      end

      if rec.day_of_month <= today.day
        alerts << {
          id: "recurring-due-#{rec.id}-#{today.strftime('%Y%m')}",
          icon: "🔁",
          tone: "amber",
          title: "Pago fijo pendiente: #{rec.description}",
          body: "Correspondía al día #{rec.day_of_month} (#{rec.amount} #{rec.currency}). Regístralo en 1 clic.",
          url: "/recurring_expenses"
        }
      elsif rec.day_of_month <= today.day + 2
        alerts << {
          id: "recurring-soon-#{rec.id}-#{today.strftime('%Y%m')}",
          icon: "📅",
          tone: "indigo",
          title: "Pago fijo próximo: #{rec.description}",
          body: "Se acerca el día #{rec.day_of_month} (#{rec.amount} #{rec.currency}).",
          url: "/recurring_expenses"
        }
      end
    end

    # 3. Buenas noticias: Cobros de sueldo hoy o mañana
    workspace.salary_installments.ordered_by_day.each do |inst|
      if inst.pay_day == today.day
        alerts << {
          id: "salary-today-#{inst.id}-#{today.strftime('%Y%m%d')}",
          icon: "🎉",
          tone: "emerald",
          title: "¡Hoy te cae #{inst.label}!",
          body: "Se suman $#{inst.amount.to_i} a tu Disponible en Mano HOY.",
          url: "/"
        }
      elsif inst.pay_day == today.day + 1
        alerts << {
          id: "salary-tomorrow-#{inst.id}-#{today.strftime('%Y%m%d')}",
          icon: "💵",
          tone: "emerald",
          title: "Mañana te cae #{inst.label}",
          body: "Prepárate: mañana recibes $#{inst.amount.to_i} (día #{inst.pay_day}).",
          url: "/"
        }
      end
    end

    # 4. Super Admin: pagos de clientes pendientes por aprobar
    if user.super_admin?
      pending_count = PaymentReport.pending.count
      if pending_count.positive?
        alerts << {
          id: "admin-payments-#{pending_count}",
          icon: "👑",
          tone: "amber",
          title: "#{pending_count} pago(s) de clientes por aprobar",
          body: "Revisa los comprobantes de Pago Móvil / Binance en Super Admin.",
          url: "/admin"
        }
      end
    end

    alerts
  end
end
