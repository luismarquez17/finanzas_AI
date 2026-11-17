# frozen_string_literal: true

class TransactionsController < ApplicationController
  before_action :set_workspace
  before_action :set_transaction, only: %i[edit update destroy]

  def index
    @transactions = @workspace.transactions.chronological.includes(:category)
    @transactions_by_date = @transactions.group_by { |t| t.occurred_at.to_date }
  end

  def new
    @transaction = @workspace.transactions.build(
      transaction_type: params[:type] == "income" ? :income : :expense,
      currency: @workspace.base_currency,
      occurred_at: Time.current
    )
    @categories = @workspace.categories.order(:name)
  end

  def create
    @transaction = @workspace.transactions.build(transaction_params)

    if @transaction.save
      redirect_to root_path, notice: "#{@transaction.expense? ? 'Gasto' : 'Ingreso'} registrado con éxito."
    else
      @categories = @workspace.categories.order(:name)
      render :new, status: :unprocessable_entity
    end
  end

  def edit
    @categories = @workspace.categories.order(:name)
  end

  def update
    if @transaction.update(transaction_params)
      redirect_to transactions_path, notice: "Movimiento actualizado."
    else
      @categories = @workspace.categories.order(:name)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @transaction.destroy
    redirect_to transactions_path, notice: "Movimiento eliminado."
  end

  private

  def set_workspace
    @workspace = current_workspace
  end

  def set_transaction
    @transaction = @workspace.transactions.find(params[:id])
  end

  def transaction_params
    params.require(:transaction).permit(
      :category_id,
      :amount,
      :currency,
      :exchange_rate,
      :amount_in_base_currency,
      :transaction_type,
      :description,
      :occurred_at,
      :source
    )
  end
end
