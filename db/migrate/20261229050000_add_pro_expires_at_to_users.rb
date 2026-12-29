# frozen_string_literal: true

class AddProExpiresAtToUsers < ActiveRecord::Migration[7.1]
  def change
    add_column :users, :pro_expires_at, :datetime
  end
end
