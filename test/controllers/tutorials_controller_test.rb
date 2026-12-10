# frozen_string_literal: true

require "test_helper"

class TutorialsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "tour_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Tour Tester"
    )
    sign_in @user
  end

  test "tracks seen tutorials independently per area and resets all" do
    # First visit to dashboard shows dashboard tutorial
    get root_url
    assert_response :success
    assert_includes response.body, 'data-tutorial-should-run-value="true"'
    assert_includes response.body, 'data-tutorial-area-value="dashboard"'

    # Complete only dashboard
    post users_complete_onboarding_url, params: { area: "dashboard" }, as: :json
    assert_response :success
    assert @user.reload.tutorial_seen?("dashboard")
    assert_not @user.tutorial_seen?("reports")

    # Dashboard no longer runs tutorial, but /reports STILL runs its own tutorial on first visit
    get root_url
    assert_includes response.body, 'data-tutorial-should-run-value="false"'

    get reports_url
    assert_response :success
    assert_includes response.body, 'data-tutorial-should-run-value="true"'
    assert_includes response.body, 'data-tutorial-area-value="reports"'

    # Reset all tutorials
    post users_reset_onboarding_url
    assert_redirected_to root_path
    assert_not @user.reload.tutorial_seen?("dashboard")
    assert_not @user.tutorial_seen?("reports")
  end
end
