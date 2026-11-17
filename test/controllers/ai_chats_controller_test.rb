# frozen_string_literal: true

require "test_helper"

class AiChatsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "ai_ctrl_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Chat Tester"
    )
    sign_in @user
  end

  test "processes chat message and returns JSON reply" do
    post ai_chat_url, params: { message: "Gasté 10$ en café" }, as: :json
    assert_response :success

    json = JSON.parse(response.body)
    assert json["reply"].present?
    assert_equal 1, json["created_count"]
    assert json["metrics"].present?
  end
end
