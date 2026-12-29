# frozen_string_literal: true

class CommitmentsController < ApplicationController
  before_action :set_workspace

  def index
    @plan = CommitmentPlannerService.analyze(@workspace)
    @commitment = @workspace.financial_commitments.build(currency: @workspace.base_currency)
    @paid_commitments = @workspace.financial_commitments.paid.order(updated_at: :desc).limit(10)
    @categories = @workspace.categories.order(:name)
    @creditor_totals = @workspace.financial_commitments.active
                                 .where.not(creditor: [nil, ""])
                                 .group_by { |c| c.creditor.strip }
                                 .transform_values { |list| list.sum(&:remaining_in_base_currency).round(2) }
  end

  def create
    @commitment = @workspace.financial_commitments.build(commitment_params)

    if @commitment.save
      redirect_to commitments_path, notice: "✅ Compromiso '#{@commitment.title}' agregado al plan inteligente."
    else
      @plan = CommitmentPlannerService.analyze(@workspace)
      @paid_commitments = @workspace.financial_commitments.paid.order(updated_at: :desc).limit(10)
      @categories = @workspace.categories.order(:name)
      render :index, status: :unprocessable_entity
    end
  end

  def pay
    commitment = @workspace.financial_commitments.find(params[:id])
    amount = params[:payment_amount].presence&.to_f || commitment.remaining_amount

    if commitment.apply_payment!(amount)
      msg = commitment.reload.paid? ? "🎉 ¡'#{commitment.title}' liquidado por completo!" : "✅ Abono de #{amount} #{commitment.currency} registrado en '#{commitment.title}'."
      redirect_to commitments_path, notice: msg
    else
      redirect_to commitments_path, alert: "Ingresa un monto válido para abonar."
    end
  end

  def add_charge
    commitment = @workspace.financial_commitments.find(params[:id])
    amount = params[:charge_amount].to_f

    if commitment.add_charge!(amount)
      redirect_to commitments_path, notice: "➕ Se sumaron #{amount} #{commitment.currency} a '#{commitment.title}'. Deuda total pendiente: #{commitment.remaining_amount} #{commitment.currency}."
    else
      redirect_to commitments_path, alert: "Ingresa un monto válido para sumar a la deuda."
    end
  end

  def destroy
    commitment = @workspace.financial_commitments.find(params[:id])
    commitment.destroy!
    redirect_to commitments_path, notice: "Compromiso eliminado."
  end

  private

  def set_workspace
    @workspace = current_workspace
  end

  def commitment_params
    params.require(:financial_commitment).permit(
      :title, :creditor, :total_amount, :currency, :due_date, :priority, :interest_rate, :category_id
    )
  end
end
