# frozen_string_literal: true

class Workspace < ApplicationRecord
  belongs_to :user
  has_many :categories, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :exchange_rates, dependent: :destroy
  has_many :recurring_expenses, dependent: :destroy
  has_many :salary_installments, dependent: :destroy
  has_many :financial_commitments, dependent: :destroy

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
    return [total_income(month) - total_expense(month), 0].max unless monthly_salary.positive?

    monthly_salary - total_expense(month)
  end

  def salary_consumed_percentage(month = Date.current)
    base_pool = monthly_salary.positive? ? monthly_salary : total_monthly_budget
    return 0 if base_pool.blank? || base_pool.zero?

    ((total_expense(month) / base_pool) * 100).round(1)
  end

  def segmented_salary?
    salary_installments.exists?
  end

  def salary_received_so_far(month = Date.current)
    return monthly_salary unless segmented_salary?

    salary_installments.select { |inst| inst.received_in_month?(month) }.sum(&:amount)
  end

  def salary_pending_to_receive(month = Date.current)
    return 0.0 unless segmented_salary?

    [monthly_salary - salary_received_so_far(month), 0].max
  end

  def next_salary_installment(month = Date.current)
    return nil unless segmented_salary?

    salary_installments.ordered_by_day.find { |inst| !inst.received_in_month?(month) }
  end

  def cash_available_now(month = Date.current)
    end_of_period = month.end_of_month.end_of_day

    if segmented_salary?
      carryover = if created_at < month.beginning_of_month.beginning_of_day
                    prev_month = month - 1.month
                    prev_in = salary_received_so_far(prev_month) + total_income(prev_month) - total_expense(prev_month)
                    [prev_in, 0.0].max
                  else
                    0.0
                  end
      return (carryover + salary_received_so_far(month) + total_income(month) - total_expense(month)).round(2)
    end

    return (monthly_salary - total_expense(month)).round(2) if monthly_salary.positive?

    cumulative_income = transactions.where("occurred_at <= ?", end_of_period).income.sum(:amount_in_base_currency)
    cumulative_expense = transactions.where("occurred_at <= ?", end_of_period).expense.sum(:amount_in_base_currency)
    [(cumulative_income - cumulative_expense).round(2), 0.0].max
  end

  def daily_spend_allowance(month = Date.current)
    days_in_month = month.end_of_month.day
    is_current_month = month.month == Date.current.month && month.year == Date.current.year
    current_day = is_current_month ? Date.current.day : 1

    if segmented_salary? && is_current_month
      upcoming = next_salary_installment(month)
      target_day = upcoming ? [upcoming.pay_day, days_in_month].min : days_in_month
      days_until_next = [target_day - current_day + 1, 1].max
      available = cash_available_now(month)
      return 0.0 if available <= 0

      return (available / days_until_next).round(2)
    end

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
