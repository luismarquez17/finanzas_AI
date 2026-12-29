# frozen_string_literal: true

class CreateFinancialCommitments < ActiveRecord::Migration[8.0]
  def change
    create_table :financial_commitments do |t|
      t.references :workspace, null: false, foreign_key: true
      t.references :category, null: true, foreign_key: true
      t.string :title, null: false
      t.string :creditor
      t.decimal :total_amount, precision: 12, scale: 2, null: false
      t.decimal :paid_amount, precision: 12, scale: 2, default: 0.0, null: false
      t.string :currency, default: "USD", null: false
      t.date :due_date
      t.integer :priority, default: 0, null: false # 0: normal, 1: high, 2: urgent
      t.decimal :interest_rate, precision: 6, scale: 2, default: 0.0, null: false
      t.integer :status, default: 0, null: false # 0: pending, 1: partial, 2: paid

      t.timestamps
    end
    add_index :financial_commitments, [:workspace_id, :status]
    add_index :financial_commitments, :due_date
  end
end
