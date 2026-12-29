# frozen_string_literal: true

class CreatePaymentSettingsAndReports < ActiveRecord::Migration[8.0]
  def change
    create_table :payment_settings do |t|
      t.string :pagomovil_bank, default: "Banco por configurar", null: false
      t.string :pagomovil_id, default: "V-00000000", null: false
      t.string :pagomovil_phone, default: "0424-6208725", null: false
      t.string :binance_pay_id, default: "Por configurar", null: false
      t.string :binance_email, default: ""
      t.string :whatsapp_number, default: "584246208725", null: false
      t.decimal :lifetime_price_usd, precision: 12, scale: 2, default: 9.0, null: false
      t.decimal :pro_price_usd, precision: 12, scale: 2, default: 4.0, null: false

      t.timestamps
    end

    create_table :payment_reports do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :plan_tier, default: 1, null: false # 1: lifetime, 2: pro
      t.integer :payment_method, default: 0, null: false # 0: pagomovil, 1: binance
      t.integer :status, default: 0, null: false # 0: pending, 1: approved, 2: rejected
      t.string :reference_number, null: false
      t.decimal :amount_paid, precision: 12, scale: 2, null: false
      t.string :currency, default: "USD", null: false
      t.text :notes
      t.text :receipt_image_data
      t.datetime :reviewed_at

      t.timestamps
    end
    add_index :payment_reports, :status
  end
end
