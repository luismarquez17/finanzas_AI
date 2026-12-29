# frozen_string_literal: true

require "test_helper"

class NotificationsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "notif_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Notif Tester"
    )
    @workspace = @user.default_workspace
    sign_in @user
  end

  test "persists notifications_enabled permanently via toggle_notifications" do
    assert_not @user.notifications_enabled?

    post users_toggle_notifications_url, params: { enabled: true }, as: :json
    assert_response :success
    assert @user.reload.notifications_enabled?
  end

  test "generates reminders for due commitments, recurring expenses and salary paydays" do
    @workspace.financial_commitments.create!(
      title: "Pago de tarjeta",
      total_amount: 100.0,
      currency: "USD",
      due_date: Date.current + 1.day
    )
    @workspace.recurring_expenses.create!(
      description: "Internet",
      amount: 30.0,
      currency: "USD",
      day_of_month: Date.current.day
    )
    @workspace.salary_installments.create!(
      label: "Quincena",
      amount: 200.0,
      pay_day: Date.current.day
    )

    alerts = NotificationFeedService.for_user(@user, @workspace)
    titles = alerts.map { |a| a[:title] }.join(" | ")

    assert_includes titles, "Pago de tarjeta"
    assert_includes titles, "Internet"
    assert_includes titles, "Quincena"
  end
end
