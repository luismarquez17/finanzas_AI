# frozen_string_literal: true

require "test_helper"

class RealWorldSimulationTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveSupport::Testing::TimeHelpers

  setup do
    @admin = User.create!(
      email: "sim_admin_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Admin Sim",
      admin: true
    )
    PaymentSetting.current
  end

  teardown do
    travel_back
  end

  test "60-day simulation: employee forgets weekly/monthly bills, overdue commitments, and crosses year boundary" do
    travel_to Time.zone.local(2026, 12, 1, 10, 0, 0)
    user = User.create!(
      email: "sim_emp_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Empleado Quincenal",
      plan_tier: :pro,
      pro_expires_at: 90.days.from_now
    )
    ws = user.default_workspace
    sign_in user

    # Day 1 (Dec 1): configure split salary ($200 on 15th, $200 on 30th)
    post salary_installments_url, params: { salary_installment: { label: "Quincena 1", amount: 200, pay_day: 15 } }
    post salary_installments_url, params: { salary_installment: { label: "Quincena 2", amount: 200, pay_day: 30 } }
    assert_equal 400.0, ws.reload.monthly_salary.to_f

    # Create weekly recurring expense ($15 every Monday, to Carlos) and monthly ($30 on day 5)
    post recurring_expenses_url, params: {
      recurring_expense: {
        description: "Almuerzo semanal",
        creditor: "Carlos",
        amount: 15.0,
        currency: "USD",
        frequency: "weekly",
        day_of_week: 1
      }
    }
    weekly = ws.recurring_expenses.weekly.last
    assert_not_nil weekly

    post recurring_expenses_url, params: {
      recurring_expense: {
        description: "Internet Fibra",
        amount: 30.0,
        currency: "USD",
        frequency: "monthly",
        day_of_month: 5
      }
    }
    monthly = ws.recurring_expenses.monthly.last
    assert_not_nil monthly

    # Add a commitment due Dec 20
    post commitments_url, params: {
      financial_commitment: {
        title: "Préstamo personal",
        creditor: "Carlos",
        total_amount: 80.0,
        currency: "USD",
        due_date: Date.new(2026, 12, 20),
        priority: "high"
      }
    }
    commitment = ws.financial_commitments.last

    # Jump to Dec 25: user FORGOT to apply weekly expense for 3 Mondays (Dec 7, 14, 21) and forgot commitment!
    travel_to Time.zone.local(2026, 12, 25, 14, 0, 0)
    assert_equal 3, weekly.reload.missed_periods_count
    assert_equal 45.0, weekly.accumulated_debt

    alerts = NotificationFeedService.for_user(user, ws)
    assert alerts.any? { |a| a[:title].include?("Compromiso vencido") }, "Should alert overdue commitment"
    assert alerts.any? { |a| a[:title].include?("Deuda semanal") && a[:body].include?("3 semana(s)") }, "Should alert 3 missed weeks"

    # User pays ONLY 1 week -> missed_periods_count should drop from 3 to 2 (NOT 0!)
    post apply_recurring_expense_url(weekly)
    assert_equal 2, weekly.reload.missed_periods_count

    # User adds $20 extra charge to commitment, then pays $50 partial
    post add_charge_commitment_url(commitment), params: { charge_amount: 20.0 }
    assert_equal 100.0, commitment.reload.total_amount.to_f

    post pay_commitment_url(commitment), params: { payment_amount: 50.0 }
    assert commitment.reload.partial?
    assert_equal 50.0, commitment.remaining_amount

    # Check dashboard renders cleanly
    get root_url
    assert_response :success

    # Jump to Jan 1, 2027 (New Year!): user hasn't logged any January expenses yet
    # Dec received: $400 (Dec 15 + Dec 30). Dec spent: $15 (weekly) + $50 (commitment) = $65. Leftover = $335.
    travel_to Time.zone.local(2027, 1, 1, 12, 0, 0)
    ws.reload
    assert_equal 335.0, ws.cash_available_now(Date.new(2027, 1, 1)), "Cash available must carry over December leftover into January"
    get root_url
    assert_response :success
  end

  test "multicurrency entrepreneur: VES rate guard, extra workspace purchase, and CSV/PDF reports" do
    user = User.create!(
      email: "sim_biz_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Emprendedor",
      plan_tier: :pro,
      pro_expires_at: 30.days.from_now
    )
    ws = user.default_workspace
    ws.exchange_rates.create!(from_currency: "USD", to_currency: "VES", rate: 50.0, rate_label: "Oficial BCV")
    sign_in user

    # Submit a VES expense with invalid rate 1.0 -> model must guard and apply active VES rate (50.0)
    post transactions_url, params: {
      transaction: {
        transaction_type: "expense",
        amount: 500.0,
        currency: "VES",
        exchange_rate: 1.0,
        description: "Taxi Caracas",
        occurred_at: Time.current
      }
    }
    tx = ws.transactions.last
    assert_equal 10.0, tx.amount_in_base_currency.to_f, "500 VES at 50 Bs/USD must be $10 USD, not $500 USD"

    # Try to create 2nd workspace without extra slot -> blocked
    post workspaces_url, params: { workspace: { name: "Mi Tienda", base_currency: "USD" } }
    assert_redirected_to pricing_path(plan: "extra_workspace", anchor: "reportar-pago")

    # Submit payment report for extra_workspace and admin approves
    post payment_reports_url, params: {
      payment_report: {
        plan_tier: "extra_workspace",
        payment_method: "binance",
        currency: "USD",
        amount_paid: 3.0,
        reference_number: "EXTRA-001"
      }
    }
    report = user.payment_reports.last
    assert report.extra_workspace?

    sign_in @admin
    patch approve_admin_payment_report_url(report)
    assert_equal 1, user.reload.extra_workspaces_limit

    # Now user CAN create 2nd workspace
    sign_in user
    post workspaces_url, params: { workspace: { name: "Mi Tienda", base_currency: "USD" } }
    assert_redirected_to root_path
    assert_equal 2, user.workspaces.count

    # Export monthly report HTML & CSV with YYYY-MM param
    get reports_url(month: "2027-01")
    assert_response :success
    get reports_url(format: :csv, month: "2027-01")
    assert_response :success
    assert_includes response.content_type, "text/csv"
  end

  test "15-day trial expiration and 1-month Pro activation cycle" do
    travel_to Time.zone.local(2027, 1, 1, 9, 0, 0)
    user = User.create!(
      email: "sim_trial_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Usuario Prueba"
    )
    sign_in user

    get root_url
    assert_response :success
    assert user.trial_active?

    # Day 17: trial expired -> redirected to /pricing
    travel_to Time.zone.local(2027, 1, 18, 9, 0, 0)
    assert user.reload.trial_expired?
    get root_url
    assert_redirected_to pricing_path

    # User pays Pro monthly
    post payment_reports_url, params: {
      payment_report: {
        plan_tier: "pro",
        payment_method: "pagomovil",
        currency: "VES",
        amount_paid: 212.0,
        reference_number: "PRO-MONTH-1"
      }
    }
    report = user.payment_reports.last

    sign_in @admin
    patch approve_admin_payment_report_url(report)
    assert user.reload.paid_plan?
    assert_not_nil user.pro_expires_at

    sign_in user
    get root_url
    assert_response :success

    # 35 days later: Pro month expired -> redirected to /pricing again
    travel_to Time.zone.local(2027, 2, 22, 9, 0, 0)
    assert_not user.reload.paid_plan?
    get root_url
    assert_redirected_to pricing_path
  end

  test "chaotic user: deletes category in use, tests wrong reset phrase, and resets all data to zero" do
    user = User.create!(
      email: "sim_chaos_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Sin Nombre",
      plan_tier: :pro,
      pro_expires_at: 30.days.from_now
    )
    ws = user.default_workspace
    food = ws.categories.find_by(name: "Comida")
    ws.transactions.create!(amount: 25, currency: "USD", transaction_type: :expense, category: food, description: "Pizza", occurred_at: Time.current)
    ws.recurring_expenses.create!(description: "Mercado", amount: 50, currency: "USD", category: food, day_of_month: 1)
    ws.financial_commitments.create!(title: "Cuenta", total_amount: 40, currency: "USD", category: food)
    sign_in user

    # Deleting category referenced by transactions, recurring_expenses, and commitments must NOT crash
    assert_difference -> { ws.categories.count }, -1 do
      delete category_url(food)
    end
    assert_redirected_to categories_path

    # Update profile name
    patch users_update_profile_url, params: { name: "Luis Marquez" }
    assert_equal "Luis Marquez", user.reload.name

    # Wrong confirmation phrase must NOT wipe data
    post users_reset_data_url, params: { confirm_phrase: "cancelar" }
    assert_equal 1, ws.transactions.count

    # Exact REINICIAR phrase wipes everything to zero
    post users_reset_data_url, params: { confirm_phrase: "REINICIAR" }
    assert_redirected_to root_path
    assert_equal 0, ws.transactions.count
    assert_equal 0, ws.recurring_expenses.count
    assert_equal 0, ws.financial_commitments.count
    assert_equal 0.0, ws.reload.monthly_salary.to_f
    assert_equal 0.0, ws.total_monthly_budget.to_f
    assert_equal 0.0, ws.cash_available_now.to_f
  end

  test "concurrent multi-user activity preserves strict workspace isolation" do
    users = 5.times.map do |i|
      User.create!(
        email: "sim_concurrent_#{i}_#{SecureRandom.hex(4)}@finanzas.ai",
        password: "password123",
        name: "User #{i}",
        plan_tier: :pro,
        pro_expires_at: 30.days.from_now
      )
    end

    threads = users.each_with_index.map do |u, idx|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          ws = u.default_workspace
          5.times do |day|
            ws.transactions.create!(
              amount: (idx + 1) * 10.0,
              currency: "USD",
              transaction_type: :expense,
              description: "Gasto día #{day + 1}",
              occurred_at: Time.current.beginning_of_month + day.hours
            )
          end
        end
      end
    end
    threads.each(&:join)

    users.each_with_index do |u, idx|
      ws = u.default_workspace.reload
      assert_equal 5, ws.transactions.count
      assert_equal ((idx + 1) * 50.0), ws.total_expense.to_f
    end
  end
end
