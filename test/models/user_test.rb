# frozen_string_literal: true

require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "automatically creates default Personal workspace and 8 categories upon registration" do
    user = User.create!(
      email: "carlos_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Carlos"
    )

    assert_not_nil user.default_workspace
    assert_equal "Personal", user.default_workspace.name
    assert_equal "USD", user.default_workspace.base_currency
    assert_equal true, user.default_workspace.auto_sync_sheets
    assert_equal 8, user.default_workspace.categories.count

    expected_categories = %w[Comida Transporte Hogar Salud Ocio Servicios Compras Otros]
    assert_equal expected_categories.sort, user.default_workspace.categories.pluck(:name).sort
  end

  test "from_omniauth creates or updates user and tokens" do
    auth_data = Struct.new(:uid, :info, :credentials).new(
      "google_123456",
      Struct.new(:email, :name).new("google_user@finanzas.ai", "Google Tester"),
      Struct.new(:token, :refresh_token, :expires_at).new("token_abc", "refresh_xyz", Time.now.to_i + 3600)
    )

    user = User.from_omniauth(auth_data)
    assert_equal "google_123456", user.google_uid
    assert_equal "google_user@finanzas.ai", user.email
    assert_equal "token_abc", user.google_access_token
    assert_equal "refresh_xyz", user.google_refresh_token
    assert user.google_token_valid?
  end
end
