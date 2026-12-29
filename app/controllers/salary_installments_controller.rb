# frozen_string_literal: true

class SalaryInstallmentsController < ApplicationController
  before_action :set_workspace

  def create
    @installment = @workspace.salary_installments.build(installment_params)

    if @installment.save
      redirect_to root_path, notice: "✅ Cobro '#{@installment.label}' ($#{@installment.amount.to_i} el día #{@installment.pay_day}) agregado. Tu sueldo mensual total ahora es $#{@workspace.reload.monthly_salary.to_i}."
    else
      redirect_to root_path, alert: "No se pudo agregar el cobro: #{@installment.errors.full_messages.join(', ')}"
    end
  end

  def destroy
    installment = @workspace.salary_installments.find(params[:id])
    installment.destroy!
    new_total = @workspace.salary_installments.sum(:amount)
    @workspace.update!(monthly_salary: new_total) if @workspace.salary_installments.exists? || new_total.zero?
    redirect_to root_path, notice: "Cobro eliminado. Sueldo mensual ajustado a $#{@workspace.reload.monthly_salary.to_i}."
  end

  private

  def set_workspace
    @workspace = current_workspace
  end

  def installment_params
    params.require(:salary_installment).permit(:label, :amount, :pay_day)
  end
end
