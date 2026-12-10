# frozen_string_literal: true

class CreateRecurringExpenses < ActiveRecord::Migration[8.0]
  def change
    create_table :recurring_expenses do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :category, null: true, foreign_key: true
      t.string :description, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :currency, default: "USD", null: false
      t.integer :transaction_type, default: 0, null: false
      t.integer :day_of_month, default: 1, null: false
      t.datetime :last_applied_at

      t.timestamps
    end
  end
end
