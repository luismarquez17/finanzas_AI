# frozen_string_literal: true

class Category < ApplicationRecord
  belongs_to :workspace
  has_many :transactions, dependent: :nullify
  has_many :recurring_expenses, dependent: :nullify
  has_many :financial_commitments, dependent: :nullify

  validates :name, presence: true

  def spent_this_month(month = Date.current)
    start_date = month.beginning_of_month.beginning_of_day
    end_date = month.end_of_month.end_of_day
    transactions.expense.where(occurred_at: start_date..end_date).sum(:amount_in_base_currency)
  end

  def budget_percentage(month = Date.current)
    return 0 if monthly_budget.blank? || monthly_budget.zero?

    ((spent_this_month(month) / monthly_budget) * 100).round(1)
  end

  def over_budget?(month = Date.current)
    monthly_budget.present? && monthly_budget.positive? && spent_this_month(month) > monthly_budget
  end
end
