# frozen_string_literal: true

class CreateTransactions < ActiveRecord::Migration[8.0]
  def change
    create_table :transactions do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :category, null: true, foreign_key: true
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :currency, default: "USD", null: false
      t.decimal :exchange_rate, precision: 12, scale: 4, default: 1.0, null: false
      t.decimal :amount_in_base_currency, precision: 12, scale: 2, null: false
      t.integer :transaction_type, default: 0, null: false # 0: expense, 1: income
      t.string :description
      t.datetime :occurred_at, null: false
      t.integer :source, default: 0, null: false # 0: manual, 1: voice_ai, 2: text_ai, 3: receipt_ai
      t.boolean :synced_to_sheet, default: false, null: false

      t.timestamps
    end
    add_index :transactions, [:workspace_id, :occurred_at]
    add_index :transactions, :transaction_type
  end
end
