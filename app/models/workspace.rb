# frozen_string_literal: true

class Workspace < ApplicationRecord
  belongs_to :user
  has_many :categories, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :exchange_rates, dependent: :destroy

  validates :name, presence: true
  validates :base_currency, presence: true

  def current_month_transactions(month = Date.current)
    start_date = month.beginning_of_month.beginning_of_day
    end_date = month.end_of_month.end_of_day
    transactions.where(occurred_at: start_date..end_date)
  end

  def total_income(month = Date.current)
    current_month_transactions(month).income.sum(:amount_in_base_currency)
  end

  def total_expense(month = Date.current)
    current_month_transactions(month).expense.sum(:amount_in_base_currency)
  end

  def net_balance(month = Date.current)
    total_income(month) - total_expense(month)
  end

  def total_monthly_budget
    categories.sum(:monthly_budget)
  end

  def budget_remaining(month = Date.current)
    [total_monthly_budget - total_expense(month), 0].max
  end
end
