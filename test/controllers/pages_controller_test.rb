# frozen_string_literal: true

require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "renders public landing with comparativa, quiz, pricing, privacy and terms pages" do
    get landing_url
    assert_response :success
    assert_includes response.body, "Sin FinanzasAI"
    assert_includes response.body, "Con FinanzasAI"
    assert_includes response.body, "data-controller=\"landing-quiz\""

    get pricing_url
    assert_response :success

    get privacy_url
    assert_response :success

    get terms_url
    assert_response :success
  end

  test "saves onboarding quiz preferences and applies them on registration" do
    post onboarding_preferences_url,
         params: { goal: "business", income_type: "installments", base_currency: "EUR" },
         as: :json
    assert_response :success

    post user_registration_url, params: {
      user: {
        name: "Emprendedor",
        email: "biz_#{SecureRandom.hex(4)}@finanzas.ai",
        password: "password123"
      }
    }
    assert_redirected_to root_path

    user = User.order(:id).last
    assert_equal "Mi Negocio", user.default_workspace.name
    assert_equal "EUR", user.default_workspace.base_currency
  end
end
