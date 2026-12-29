# frozen_string_literal: true

class DashboardController < ApplicationController
  def index
    @workspace = current_workspace
    unless @workspace
      redirect_to new_workspace_path and return
    end

    @month = parse_month(params[:month])
    @prev_month = (@month - 1.month).strftime("%Y-%m")
    @next_month = (@month + 1.month).strftime("%Y-%m")

    @total_income = @workspace.total_income(@month)
    @total_expense = @workspace.total_expense(@month)
    @net_balance = @workspace.net_balance(@month)
    @total_budget = @workspace.total_monthly_budget
    @budget_remaining = @workspace.budget_remaining(@month)

    @categories = @workspace.categories.order(:name)
    @salary_installments = @workspace.salary_installments.ordered_by_day
    @recent_transactions = @workspace.current_month_transactions(@month).chronological.includes(:category).limit(10)
    @new_transaction = @workspace.transactions.build(currency: @workspace.base_currency, occurred_at: Time.current)

    @category_breakdown = build_category_breakdown
  end

  private

  def parse_month(raw)
    return Date.current if raw.blank?

    raw.length == 7 ? Date.strptime(raw, "%Y-%m") : Date.parse(raw)
  rescue ArgumentError
    Date.current
  end

  def build_category_breakdown
    return [] if @total_expense.zero?

    palette = %w[#10B981 #3B82F6 #F59E0B #EF4444 #8B5CF6 #EC4899 #06B6D4 #6B7280]
    offset = 0.0

    @categories.each_with_index.filter_map do |cat, idx|
      spent = cat.spent_this_month(@month).to_f
      next if spent <= 0

      pct = ((spent / @total_expense.to_f) * 100).round(1)
      item = {
        name: cat.name,
        icon: cat.icon.presence || "🏷️",
        color: cat.color.presence || palette[idx % palette.length],
        spent: spent,
        percentage: pct,
        dash_offset: -offset
      }
      offset += pct
      item
    end.sort_by { |c| -c[:spent] }
  end
end
