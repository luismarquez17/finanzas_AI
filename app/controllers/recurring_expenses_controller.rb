# frozen_string_literal: true

class RecurringExpensesController < ApplicationController
  before_action :set_workspace

  def index
    @frequency_filter = params[:frequency].to_s.presence_in(%w[all monthly weekly]) || "all"
    @recurring_expenses = @workspace.recurring_expenses.includes(:category).order(:frequency, :day_of_month, :day_of_week, :description)
    @recurring_expenses = @recurring_expenses.public_send(@frequency_filter) if @frequency_filter.in?(%w[monthly weekly])

    default_freq = @frequency_filter == "weekly" ? :weekly : :monthly
    @recurring_expense = @workspace.recurring_expenses.build(currency: @workspace.base_currency, frequency: default_freq, day_of_month: 1, day_of_week: 1)
    @categories = @workspace.categories.order(:name)

    all_items = @workspace.recurring_expenses.to_a
    @total_accumulated_debt = all_items.sum(&:accumulated_debt_in_base_currency).round(2)
    @creditor_debts = all_items.select { |r| r.creditor.present? && r.accumulated_debt_in_base_currency.positive? }
                               .group_by { |r| r.creditor.strip }
                               .transform_values { |list| list.sum(&:accumulated_debt_in_base_currency).round(2) }
  end

  def create
    @recurring_expense = @workspace.recurring_expenses.build(recurring_params)

    if @recurring_expense.save
      redirect_to recurring_expenses_path(frequency: @recurring_expense.frequency), notice: "Gasto fijo '#{@recurring_expense.description}' guardado."
    else
      @frequency_filter = @recurring_expense.frequency.presence || "all"
      @recurring_expenses = @workspace.recurring_expenses.includes(:category).order(:frequency, :day_of_month, :day_of_week, :description)
      @categories = @workspace.categories.order(:name)
      render :index, status: :unprocessable_entity
    end
  end

  def apply
    item = @workspace.recurring_expenses.find(params[:id])
    item.apply_to_month!
    redirect_back fallback_location: recurring_expenses_path, notice: "✓ '#{item.description}' registrado en tus movimientos del mes."
  end

  def destroy
    item = @workspace.recurring_expenses.find(params[:id])
    item.destroy
    redirect_to recurring_expenses_path, notice: "Gasto fijo eliminado."
  end

  private

  def set_workspace
    @workspace = current_workspace
  end

  def recurring_params
    params.require(:recurring_expense).permit(:description, :amount, :currency, :category_id, :transaction_type, :frequency, :day_of_month, :day_of_week, :creditor)
  end
end
