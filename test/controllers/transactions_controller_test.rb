# frozen_string_literal: true

require "test_helper"

class TransactionsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "tx_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Tx Tester"
    )
    @workspace = @user.default_workspace
    @food = @workspace.categories.find_by(name: "Comida")
    @transaction = @workspace.transactions.create!(
      amount: 100.0,
      currency: "VES",
      exchange_rate: 50.0,
      transaction_type: :expense,
      description: "Empanadas",
      category: @food,
      occurred_at: Time.current
    )
    sign_in @user
  end

  test "renders edit page and recalculates base currency on update" do
    get edit_transaction_url(@transaction)
    assert_response :success

    patch transaction_url(@transaction), params: {
      transaction: {
        amount: 200.0,
        currency: "VES",
        exchange_rate: 50.0,
        description: "Empanadas y café"
      }
    }
    assert_redirected_to transactions_path
    @transaction.reload
    assert_equal 200.0, @transaction.amount.to_f
    assert_equal 4.0, @transaction.amount_in_base_currency.to_f
    assert_equal "Empanadas y café", @transaction.description
  end

  test "filters transactions by search query" do
    @workspace.transactions.create!(
      amount: 10.0,
      currency: "USD",
      transaction_type: :expense,
      description: "Carrera de taxi",
      occurred_at: Time.current
    )

    get transactions_url(q: "Empanadas")
    assert_response :success
    assert_includes response.body, "Empanadas"
    assert_not_includes response.body, "Carrera de taxi"
  end
end
