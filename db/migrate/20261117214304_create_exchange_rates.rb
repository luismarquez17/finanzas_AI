# frozen_string_literal: true

class CreateExchangeRates < ActiveRecord::Migration[8.0]
  def change
    create_table :exchange_rates do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :from_currency, null: false
      t.string :to_currency, null: false
      t.decimal :rate, precision: 12, scale: 4, null: false
      t.string :rate_label

      t.timestamps
    end
    add_index :exchange_rates, [:workspace_id, :from_currency, :to_currency], unique: true, name: "idx_exchange_rates_workspace_currencies"
  end
end
