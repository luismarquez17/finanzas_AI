# frozen_string_literal: true

require "test_helper"

class WebhooksPaymentsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(
      email: "buyer_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Buyer"
    )
    @previous_secret = ENV["PAYMENT_WEBHOOK_SECRET"]
    ENV["PAYMENT_WEBHOOK_SECRET"] = "super_secret_test_123"
  end

  teardown do
    ENV["PAYMENT_WEBHOOK_SECRET"] = @previous_secret
  end

  test "rejects request with invalid webhook secret" do
    post webhooks_payments_url,
         params: { email: @user.email, plan_tier: "lifetime" },
         headers: { "X-Webhook-Secret" => "wrong_secret" },
         as: :json

    assert_response :unauthorized
    assert_equal "free", @user.reload.plan_tier
  end

  test "upgrades user plan_tier when valid secret and email are provided" do
    post webhooks_payments_url,
         params: { email: @user.email, plan_tier: "lifetime" },
         headers: { "X-Webhook-Secret" => "super_secret_test_123" },
         as: :json

    assert_response :success
    assert_equal "lifetime", @user.reload.plan_tier
  end
end
