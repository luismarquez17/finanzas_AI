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

    update!(last_applied_at: Time.current)
    transaction
  end
end
