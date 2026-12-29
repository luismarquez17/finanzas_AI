# frozen_string_literal: true

class PaymentSetting < ApplicationRecord
  validates :pagomovil_bank, :pagomovil_id, :pagomovil_phone, :binance_pay_id, :whatsapp_number, presence: true
  validates :lifetime_price_usd, :pro_price_usd, :extra_workspace_price_usd, numericality: { greater_than: 0 }

  def self.current
    first_or_create!(
      pagomovil_bank: ENV.fetch("PAGOMOVIL_BANK", "Banco de Venezuela"),
      pagomovil_id: ENV.fetch("PAGOMOVIL_ID", "V-00000000"),
      pagomovil_phone: ENV.fetch("PAGOMOVIL_PHONE", "0424-6208725"),
      binance_pay_id: ENV.fetch("BINANCE_PAY_ID", "Por configurar"),
      binance_email: ENV.fetch("BINANCE_EMAIL", ""),
      whatsapp_number: ENV.fetch("WHATSAPP_NUMBER", "584246208725"),
      lifetime_price_usd: 9.0,
      pro_price_usd: 4.0,
      extra_workspace_price_usd: 3.0
    )
  end

  def whatsapp_clean_number
    whatsapp_number.to_s.gsub(/\D/, "")
  end
end
