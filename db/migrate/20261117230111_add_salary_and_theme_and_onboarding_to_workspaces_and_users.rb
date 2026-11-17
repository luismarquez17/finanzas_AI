# frozen_string_literal: true

class AddSalaryAndThemeAndOnboardingToWorkspacesAndUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :workspaces, :monthly_salary, :decimal, precision: 12, scale: 2, default: 0.0, null: false
    add_column :workspaces, :currency_rate_updated_at, :datetime

    add_column :users, :theme_preference, :string, default: "cyber_emerald", null: false
    add_column :users, :onboarded, :boolean, default: false, null: false
  end
end
