# frozen_string_literal: true

class ExchangeRate < ApplicationRecord
  belongs_to :workspace

  validates :from_currency, presence: true
  validates :to_currency, presence: true
  validates :rate, presence: true, numericality: { greater_than: 0 }
  validates :from_currency, uniqueness: { scope: [:workspace_id, :to_currency], case_sensitive: false }

  before_save :normalize_currencies

  private

  def normalize_currencies
    self.from_currency = from_currency.to_s.upcase.strip
    self.to_currency = to_currency.to_s.upcase.strip
  end
end
