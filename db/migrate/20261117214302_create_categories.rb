# frozen_string_literal: true

class CreateCategories < ActiveRecord::Migration[8.0]
  def change
    create_table :categories do |t|
      t.references :workspace, null: false, foreign_key: true
      t.string :name, null: false
      t.string :icon
      t.string :color
      t.decimal :monthly_budget, precision: 12, scale: 2, default: 0.0, null: false

      t.timestamps
    end
    add_index :categories, [:workspace_id, :name]
  end
end
