# frozen_string_literal: true

class DashboardController < ApplicationController
  def index
    @workspace = current_workspace
    unless @workspace
      redirect_to new_workspace_path and return
    end

    @month = params[:month] ? Date.parse(params[:month]) : Date.current
    @total_income = @workspace.total_income(@month)
    @total_expense = @workspace.total_expense(@month)
    @net_balance = @workspace.net_balance(@month)
    @total_budget = @workspace.total_monthly_budget
    @budget_remaining = @workspace.budget_remaining(@month)

    @categories = @workspace.categories.order(:name)
    @recent_transactions = @workspace.transactions.chronological.limit(10)
    @new_transaction = @workspace.transactions.build(currency: @workspace.base_currency, occurred_at: Time.current)
  end
end
