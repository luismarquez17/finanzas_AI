# frozen_string_literal: true

class DeviseCreateUsers < ActiveRecord::Migration[8.0]
  def change
    create_table :users do |t|
      ## Database authenticatable
      t.string :email,              null: false, default: ""
      t.string :encrypted_password, null: false, default: ""

      ## Recoverable
      t.string   :reset_password_token
      t.datetime :reset_password_sent_at

      ## Rememberable
      t.datetime :remember_created_at

      ## Custom fields for FinanzasAI
      t.string   :name
      t.string   :google_uid
      t.text     :google_access_token
      t.text     :google_refresh_token
      t.datetime :google_token_expires_at
      t.integer  :plan_tier, default: 0, null: false
      t.integer  :ai_credits_used, default: 0, null: false

      t.timestamps null: false
    end

    add_index :users, :email,                unique: true
    add_index :users, :reset_password_token, unique: true
    add_index :users, :google_uid,           unique: true
  end
end
