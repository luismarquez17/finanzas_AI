# frozen_string_literal: true

class Transaction < ApplicationRecord
  belongs_to :workspace
  belongs_to :category, optional: true

  enum :transaction_type, { expense: 0, income: 1 }, default: :expense
  enum :source, { manual: 0, voice_ai: 1, text_ai: 2, receipt_ai: 3 }, default: :manual

  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true
  validates :exchange_rate, presence: true, numericality: { greater_than: 0 }
  validates :amount_in_base_currency, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :occurred_at, presence: true

  before_validation :set_defaults_and_base_amount
  after_create_commit :enqueue_sheet_sync

  scope :chronological, -> { order(occurred_at: :desc, created_at: :desc) }
  scope :this_month, -> { where(occurred_at: Time.current.beginning_of_month..Time.current.end_of_month) }

  private

  def enqueue_sheet_sync
    return unless workspace&.auto_sync_sheets?
    return unless workspace.user&.can_sync_sheets?
    return unless workspace.user&.google_access_token.present? || workspace.user&.google_refresh_token.present?

    AppendTransactionToSheetJob.perform_later(id)
  end

  def set_defaults_and_base_amount
    self.occurred_at ||= Time.current
    return unless workspace

    self.currency ||= workspace.base_currency

    if currency.to_s.upcase == workspace.base_currency.to_s.upcase
      self.exchange_rate = 1.0
      self.amount_in_base_currency = amount
    elsif amount.present? && (amount_in_base_currency.blank? || amount_in_base_currency.zero? || amount_changed? || currency_changed? || exchange_rate_changed?)
      # If VES is submitted with default/invalid rate <= 1, auto-use the workspace's active VES rate
      if currency.to_s.upcase == "VES" && workspace.base_currency.to_s.upcase == "USD" && exchange_rate.to_f <= 1.0
        self.exchange_rate = workspace.active_usd_to_ves_rate
      end
      rate = exchange_rate.presence || 1.0
      self.amount_in_base_currency = (amount / rate).round(2)
    end
  end
end
