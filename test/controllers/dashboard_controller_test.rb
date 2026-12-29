# frozen_string_literal: true

require "test_helper"

class DashboardControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "tester_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Dashboard Tester"
    )
  end

  test "renders landing if unauthenticated and redirects protected routes to sign in" do
    get root_url
    assert_response :success

    get transactions_url
    assert_redirected_to new_user_session_path
  end

  test "renders dashboard when signed in" do
    sign_in @user
    get root_url
    assert_response :success
    assert_select "h2", text: /Presupuesto por Categoría/
  end

  test "manifest.json responds with standalone display" do
    get pwa_manifest_url
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal "standalone", json["display"]
    assert_equal "FinanzasAI", json["name"]
  end
end
