# frozen_string_literal: true

class RecurringExpense < ApplicationRecord
  belongs_to :workspace
  belongs_to :category, optional: true

  enum :transaction_type, { expense: 0, income: 1 }, default: :expense

  validates :description, presence: true
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true
  validates :day_of_month, inclusion: { in: 1..31 }

  def applied_this_month?
    last_applied_at.present? && last_applied_at >= Time.current.beginning_of_month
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
