# frozen_string_literal: true

require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  test "renders public landing, pricing, privacy and terms pages" do
    get landing_url
    assert_response :success

    get pricing_url
    assert_response :success

    get privacy_url
    assert_response :success

    get terms_url
    assert_response :success
  end
end
