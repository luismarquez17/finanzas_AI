# frozen_string_literal: true

class CreateWorkspaces < ActiveRecord::Migration[8.0]
  def change
    create_table :workspaces do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :base_currency, default: "USD", null: false
      t.string :google_sheet_id
      t.boolean :auto_sync_sheets, default: true, null: false

      t.timestamps
    end
    add_index :workspaces, [:user_id, :name]
  end
end
