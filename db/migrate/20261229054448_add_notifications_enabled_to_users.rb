# frozen_string_literal: true

class AddNotificationsEnabledToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :notifications_enabled, :boolean, default: false, null: false
  end
end
