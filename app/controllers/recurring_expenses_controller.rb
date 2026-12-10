# frozen_string_literal: true

class RecurringExpensesController < ApplicationController
  before_action :set_workspace

  def index
    @recurring_expenses = @workspace.recurring_expenses.includes(:category).order(:day_of_month, :description)
    @recurring_expense = @workspace.recurring_expenses.build(currency: @workspace.base_currency, day_of_month: 1)
    @categories = @workspace.categories.order(:name)
  end

  def create
    @recurring_expense = @workspace.recurring_expenses.build(recurring_params)

    if @recurring_expense.save
      redirect_to recurring_expenses_path, notice: "Gasto fijo '#{@recurring_expense.description}' guardado."
    else
      @recurring_expenses = @workspace.recurring_expenses.includes(:category).order(:day_of_month)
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
    params.require(:recurring_expense).permit(:description, :amount, :currency, :category_id, :transaction_type, :day_of_month)
  end
end
