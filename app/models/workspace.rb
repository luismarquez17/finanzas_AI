# frozen_string_literal: true

class Workspace < ApplicationRecord
  belongs_to :user
  has_many :categories, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :exchange_rates, dependent: :destroy
  has_many :recurring_expenses, dependent: :destroy

  validates :name, presence: true
  validates :base_currency, presence: true
  validates :monthly_salary, numericality: { greater_than_or_equal_to: 0 }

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
    effective_income = monthly_salary.positive? ? monthly_salary : total_income(month)
    effective_income - total_expense(month)
  end

  def salary_remaining(month = Date.current)
    return [total_monthly_budget - total_expense(month), 0].max unless monthly_salary.positive?

    monthly_salary - total_expense(month)
  end

  def salary_consumed_percentage(month = Date.current)
    base_pool = monthly_salary.positive? ? monthly_salary : total_monthly_budget
    return 0 if base_pool.blank? || base_pool.zero?

    ((total_expense(month) / base_pool) * 100).round(1)
  end

  def daily_spend_allowance(month = Date.current)
    days_in_month = month.end_of_month.day
    current_day = (month.month == Date.current.month && month.year == Date.current.year) ? Date.current.day : 1
    days_left = [days_in_month - current_day + 1, 1].max

    rem = salary_remaining(month)
    return 0.0 if rem <= 0

    (rem / days_left).round(2)
  end

  def total_monthly_budget
    categories.sum(:monthly_budget)
  end

  def budget_remaining(month = Date.current)
    [total_monthly_budget - total_expense(month), 0].max
  end

  def active_usd_to_ves_rate
    ::ExchangeRateService.usd_to_ves_rate(self)
  end

  def google_sheet_url
    return nil if google_sheet_id.blank?

    "https://docs.google.com/spreadsheets/d/#{google_sheet_id}/edit"
  end
end
