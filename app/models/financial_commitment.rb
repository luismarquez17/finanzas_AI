# frozen_string_literal: true

class FinancialCommitment < ApplicationRecord
  belongs_to :workspace
  belongs_to :category, optional: true

  enum :priority, { normal: 0, high: 1, urgent: 2 }, default: :normal
  enum :status, { pending: 0, partial: 1, paid: 2 }, default: :pending

  validates :title, presence: true
  validates :total_amount, presence: true, numericality: { greater_than: 0 }
  validates :paid_amount, numericality: { greater_than_or_equal_to: 0 }
  validates :interest_rate, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true

  scope :active, -> { where(status: %i[pending partial]) }

  def remaining_amount
    [total_amount.to_f - paid_amount.to_f, 0.0].max.round(2)
  end

  def remaining_in_base_currency
    if currency.to_s.upcase == workspace.base_currency.to_s.upcase
      remaining_amount
    elsif currency.to_s.upcase == "VES"
      rate = workspace.active_usd_to_ves_rate
      rate.positive? ? (remaining_amount / rate).round(2) : remaining_amount
    else
      remaining_amount
    end
  end

  def progress_percentage
    return 100.0 if total_amount.to_f <= 0

    [((paid_amount.to_f / total_amount.to_f) * 100).round(1), 100.0].min
  end

  def days_until_due
    return nil unless due_date

    (due_date - Date.current).to_i
  end

  def add_charge!(charge_amount)
    amt = charge_amount.to_f.round(2)
    return false if amt <= 0

    new_total = (total_amount.to_f + amt).round(2)
    new_status = paid_amount.to_f.positive? ? :partial : :pending
    update!(total_amount: new_total, status: new_status)
  end

  def apply_payment!(payment_amount_in_commitment_currency)
    amt = [payment_amount_in_commitment_currency.to_f, remaining_amount].min
    return nil if amt <= 0

    rate = currency.to_s.upcase == "VES" ? workspace.active_usd_to_ves_rate : 1.0

    transaction do
      new_paid = (paid_amount.to_f + amt).round(2)
      new_status = new_paid >= total_amount.to_f ? :paid : :partial
      update!(paid_amount: new_paid, status: new_status)

      workspace.transactions.create!(
        category: category || workspace.categories.find_by(name: "Otros") || workspace.categories.first,
        amount: amt,
        currency: currency,
        exchange_rate: rate,
        transaction_type: :expense,
        description: "Pago compromiso: #{title}",
        source: :manual,
        occurred_at: Time.current
      )
    end
  end
end
