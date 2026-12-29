# frozen_string_literal: true

class CreateSalaryInstallments < ActiveRecord::Migration[8.0]
  def change
    create_table :salary_installments do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :label, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.integer :pay_day, null: false

      t.timestamps
    end
    add_index :salary_installments, [:workspace_id, :pay_day]
  end
end
