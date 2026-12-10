# frozen_string_literal: true

require "test_helper"

class GeminiServiceTest < ActiveSupport::TestCase
  setup do
    @previous_gemini_key = ENV["GEMINI_API_KEY"]
    ENV["GEMINI_API_KEY"] = nil

    @user = User.create!(
      email: "ai_tester_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "IA Tester"
    )
    @workspace = @user.default_workspace
    @workspace.update!(monthly_salary: 500.0)
  end

  teardown do
    ENV["GEMINI_API_KEY"] = @previous_gemini_key
  end

  test "parses expenses in USD and VES from text and creates transactions" do
    result = GeminiService.process_message(
      message: "Gasté 15$ en hamburguesas y 200 bs en taxi",
      workspace: @workspace,
      user: @user
    )

    assert_equal "log_transactions", result[:intent]
    assert_equal 2, result[:created_transactions].size

    usd_trans = result[:created_transactions].find { |t| t.currency == "USD" }
    ves_trans = result[:created_transactions].find { |t| t.currency == "VES" }

    assert_not_nil usd_trans
    assert_equal 15.0, usd_trans.amount

    assert_not_nil ves_trans
    assert_equal 200.0, ves_trans.amount
  end

  test "responds to balance inquiries with personalized numbers" do
    result = GeminiService.process_message(
      message: "¿Cuánto me queda de saldo?",
      workspace: @workspace,
      user: @user
    )

    assert_equal "chat", result[:intent]
    assert_includes result[:reply], "Resumen Financiero del Mes"
    assert_includes result[:reply], "500"
  end
end
