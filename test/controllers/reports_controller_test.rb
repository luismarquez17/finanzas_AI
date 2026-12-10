# frozen_string_literal: true

require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "report_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Report Tester"
    )
    @workspace = @user.default_workspace
    @workspace.transactions.create!(
      amount: 25.0,
      currency: "USD",
      transaction_type: :expense,
      description: "Almuerzo de prueba",
      category: @workspace.categories.first,
      occurred_at: Time.current
    )
    sign_in @user
  end

  test "renders HTML report" do
    get reports_url
    assert_response :success
    assert_select "h1", text: /Estado de Cuenta/
  end

  test "exports CSV with UTF-8 BOM and transaction data" do
    get reports_url(format: :csv)
    assert_response :success
    assert_includes response.content_type, "text/csv"
    assert response.body.start_with?("\uFEFF")
    assert_includes response.body, "Almuerzo de prueba"
    assert_includes response.body, "25.0"
  end
end
