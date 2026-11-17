# frozen_string_literal: true

class ReportsController < ApplicationController
  def index
    @workspace = current_workspace
    @month = params[:month] ? Date.parse(params[:month]) : Date.current
    @transactions = @workspace.current_month_transactions(@month).chronological.includes(:category)
    @categories = @workspace.categories.order(:name)
    @rate = @workspace.active_usd_to_ves_rate

    @total_income = @workspace.total_income(@month)
    @total_expense = @workspace.total_expense(@month)
    @net_balance = @workspace.net_balance(@month)
    @salary = @workspace.monthly_salary
  end
end
