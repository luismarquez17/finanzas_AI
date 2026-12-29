# frozen_string_literal: true

class AddExtraWorkspacePricing < ActiveRecord::Migration[7.1]
  def change
    add_column :payment_settings, :extra_workspace_price_usd, :decimal, precision: 12, scale: 2, default: 3.0, null: false
    add_column :users, :extra_workspaces_limit, :integer, default: 0, null: false
  end
end
