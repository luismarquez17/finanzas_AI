# frozen_string_literal: true

class RecurringExpense < ApplicationRecord
  belongs_to :workspace
  belongs_to :category, optional: true

  enum :transaction_type, { expense: 0, income: 1 }, default: :expense
  enum :frequency, { monthly: 0, weekly: 1 }, default: :monthly

  DAYS_OF_WEEK = [
    ["Lunes", 1],
    ["Martes", 2],
    ["Miércoles", 3],
    ["Jueves", 4],
    ["Viernes", 5],
    ["Sábado", 6],
    ["Domingo", 0]
  ].freeze

  validates :description, presence: true
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true
  validates :day_of_month, inclusion: { in: 1..31 }, if: :monthly?
  validates :day_of_week, inclusion: { in: 0..6 }, if: :weekly?

  def applied_this_month?
    last_applied_at.present? && last_applied_at >= Time.current.beginning_of_month
  end

  def applied_this_week?
    last_applied_at.present? && last_applied_at >= Time.current.beginning_of_week(:monday)
  end

  def applied_this_period?
    weekly? ? applied_this_week? : applied_this_month?
  end

  def day_of_week_label
    DAYS_OF_WEEK.find { |_, val| val == day_of_week.to_i }&.first || "Lunes"
  end

  def schedule_label
    weekly? ? "Todos los #{day_of_week_label}" : "Día #{day_of_month} de cada mes"
  end

  def missed_periods_count
    return 0 unless persisted? && created_at.present?

    start_date = last_applied_at.present? ? last_applied_at.to_date + 1.day : created_at.to_date
    end_date = Date.current
    return 0 if start_date > end_date

    if weekly?
      (start_date..end_date).count { |d| d.wday == day_of_week.to_i }
    else
      # Count how many months from start_date to end_date have passed their day_of_month
      count = 0
      cursor = start_date.beginning_of_month
      while cursor <= end_date.beginning_of_month
        due_day = [day_of_month.to_i, cursor.end_of_month.day].min
        due_date = Date.new(cursor.year, cursor.month, due_day)
        count += 1 if due_date >= start_date && due_date <= end_date
        cursor = cursor.next_month
      end
      count
    end
  end

  def accumulated_debt
    (missed_periods_count * amount.to_f).round(2)
  end

  def accumulated_debt_in_base_currency
    return accumulated_debt if currency.to_s.upcase == workspace.base_currency.to_s.upcase

    if currency.to_s.upcase == "VES"
      rate = workspace.active_usd_to_ves_rate
      rate.positive? ? (accumulated_debt / rate).round(2) : accumulated_debt
    else
      accumulated_debt
    end
  end

  def apply_to_month!
    rate = currency.to_s.upcase == "VES" ? workspace.active_usd_to_ves_rate : 1.0

    transaction = workspace.transactions.create!(
      category: category,
      amount: amount,
      currency: currency,
      exchange_rate: rate,
      transaction_type: transaction_type,
      description: description,
      source: :manual,
      occurred_at: Time.current
    )

    missed = missed_periods_count
    new_applied_at = if missed > 1
                       anchor = last_applied_at || created_at || Time.current
                       weekly? ? anchor + 1.week : anchor + 1.month
                     else
                       Time.current
                     end
    update!(last_applied_at: new_applied_at)
    transaction
  end
end
