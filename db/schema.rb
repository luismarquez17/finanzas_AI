# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2026_12_29_220000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "categories", force: :cascade do |t|
    t.bigint "workspace_id", null: false
    t.string "name", null: false
    t.string "icon"
    t.string "color"
    t.decimal "monthly_budget", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "name"], name: "index_categories_on_workspace_id_and_name"
    t.index ["workspace_id"], name: "index_categories_on_workspace_id"
  end

  create_table "exchange_rates", force: :cascade do |t|
    t.bigint "workspace_id", null: false
    t.string "from_currency", null: false
    t.string "to_currency", null: false
    t.decimal "rate", precision: 12, scale: 4, null: false
    t.string "rate_label"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "from_currency", "to_currency"], name: "idx_exchange_rates_workspace_currencies", unique: true
    t.index ["workspace_id"], name: "index_exchange_rates_on_workspace_id"
  end

  create_table "financial_commitments", force: :cascade do |t|
    t.bigint "workspace_id", null: false
    t.bigint "category_id"
    t.string "title", null: false
    t.string "creditor"
    t.decimal "total_amount", precision: 12, scale: 2, null: false
    t.decimal "paid_amount", precision: 12, scale: 2, default: "0.0", null: false
    t.string "currency", default: "USD", null: false
    t.date "due_date"
    t.integer "priority", default: 0, null: false
    t.decimal "interest_rate", precision: 6, scale: 2, default: "0.0", null: false
    t.integer "status", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_financial_commitments_on_category_id"
    t.index ["due_date"], name: "index_financial_commitments_on_due_date"
    t.index ["workspace_id", "status"], name: "index_financial_commitments_on_workspace_id_and_status"
    t.index ["workspace_id"], name: "index_financial_commitments_on_workspace_id"
  end

  create_table "payment_reports", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.integer "plan_tier", default: 1, null: false
    t.integer "payment_method", default: 0, null: false
    t.integer "status", default: 0, null: false
    t.string "reference_number", null: false
    t.decimal "amount_paid", precision: 12, scale: 2, null: false
    t.string "currency", default: "USD", null: false
    t.text "notes"
    t.text "receipt_image_data"
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_payment_reports_on_status"
    t.index ["user_id"], name: "index_payment_reports_on_user_id"
  end

  create_table "payment_settings", force: :cascade do |t|
    t.string "pagomovil_bank", default: "Banco por configurar", null: false
    t.string "pagomovil_id", default: "V-00000000", null: false
    t.string "pagomovil_phone", default: "0424-6208725", null: false
    t.string "binance_pay_id", default: "Por configurar", null: false
    t.string "binance_email", default: ""
    t.string "whatsapp_number", default: "584246208725", null: false
    t.decimal "lifetime_price_usd", precision: 12, scale: 2, default: "9.0", null: false
    t.decimal "pro_price_usd", precision: 12, scale: 2, default: "4.0", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "extra_workspace_price_usd", precision: 12, scale: 2, default: "3.0", null: false
  end

  create_table "recurring_expenses", force: :cascade do |t|
    t.bigint "workspace_id", null: false
    t.bigint "category_id"
    t.string "description", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "currency", default: "USD", null: false
    t.integer "transaction_type", default: 0, null: false
    t.integer "day_of_month", default: 1, null: false
    t.integer "frequency", default: 0, null: false
    t.integer "day_of_week", default: 1, null: false
    t.string "creditor"
    t.datetime "last_applied_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_recurring_expenses_on_category_id"
    t.index ["workspace_id"], name: "index_recurring_expenses_on_workspace_id"
  end

  create_table "salary_installments", force: :cascade do |t|
    t.bigint "workspace_id", null: false
    t.string "label", null: false
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.integer "pay_day", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["workspace_id", "pay_day"], name: "index_salary_installments_on_workspace_id_and_pay_day"
    t.index ["workspace_id"], name: "index_salary_installments_on_workspace_id"
  end

  create_table "transactions", force: :cascade do |t|
    t.bigint "workspace_id", null: false
    t.bigint "category_id"
    t.decimal "amount", precision: 12, scale: 2, null: false
    t.string "currency", default: "USD", null: false
    t.decimal "exchange_rate", precision: 12, scale: 4, default: "1.0", null: false
    t.decimal "amount_in_base_currency", precision: 12, scale: 2, null: false
    t.integer "transaction_type", default: 0, null: false
    t.string "description"
    t.datetime "occurred_at", null: false
    t.integer "source", default: 0, null: false
    t.boolean "synced_to_sheet", default: false, null: false
    t.text "receipt_image_data"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_transactions_on_category_id"
    t.index ["transaction_type"], name: "index_transactions_on_transaction_type"
    t.index ["workspace_id", "occurred_at"], name: "index_transactions_on_workspace_id_and_occurred_at"
    t.index ["workspace_id"], name: "index_transactions_on_workspace_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.string "name"
    t.string "google_uid"
    t.text "google_access_token"
    t.text "google_refresh_token"
    t.datetime "google_token_expires_at"
    t.integer "plan_tier", default: 0, null: false
    t.integer "ai_credits_used", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "theme_preference", default: "cyber_emerald", null: false
    t.boolean "onboarded", default: false, null: false
    t.jsonb "seen_tutorials", default: {}, null: false
    t.boolean "admin", default: false, null: false
    t.integer "extra_workspaces_limit", default: 0, null: false
    t.datetime "pro_expires_at"
    t.boolean "notifications_enabled", default: false, null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["google_uid"], name: "index_users_on_google_uid", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  create_table "workspaces", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "base_currency", default: "USD", null: false
    t.string "google_sheet_id"
    t.boolean "auto_sync_sheets", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.decimal "monthly_salary", precision: 12, scale: 2, default: "0.0", null: false
    t.datetime "currency_rate_updated_at"
    t.index ["user_id", "name"], name: "index_workspaces_on_user_id_and_name"
    t.index ["user_id"], name: "index_workspaces_on_user_id"
  end

  add_foreign_key "categories", "workspaces"
  add_foreign_key "exchange_rates", "workspaces"
  add_foreign_key "financial_commitments", "categories"
  add_foreign_key "financial_commitments", "workspaces"
  add_foreign_key "payment_reports", "users"
  add_foreign_key "recurring_expenses", "categories"
  add_foreign_key "recurring_expenses", "workspaces"
  add_foreign_key "salary_installments", "workspaces"
  add_foreign_key "transactions", "categories"
  add_foreign_key "transactions", "workspaces"
  add_foreign_key "workspaces", "users"
end
