# frozen_string_literal: true

class TransactionsController < ApplicationController
  before_action :set_workspace
  before_action :set_transaction, only: %i[edit update destroy]

  def index
    @month = parse_month(params[:month])
    @categories = @workspace.categories.order(:name)

    scope = @workspace.transactions.includes(:category).chronological
    if params[:month].present?
      scope = scope.where(occurred_at: @month.beginning_of_month.beginning_of_day..@month.end_of_month.end_of_day)
    end
    scope = scope.where("LOWER(description) LIKE ?", "%#{params[:q].to_s.downcase.strip}%") if params[:q].present?
    scope = scope.where(category_id: params[:category_id]) if params[:category_id].present?
    scope = scope.where(transaction_type: params[:type]) if %w[expense income].include?(params[:type])

    @transactions = scope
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

  def parse_month(raw)
    return Date.current if raw.blank?

    raw.length == 7 ? Date.strptime(raw, "%Y-%m") : Date.parse(raw)
  rescue ArgumentError
    Date.current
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
