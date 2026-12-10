# frozen_string_literal: true

class AddSeenTutorialsToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :seen_tutorials, :jsonb, default: {}, null: false
  end
end
