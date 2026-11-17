# frozen_string_literal: true

require "test_helper"

class WorkspaceTest < ActiveSupport::TestCase
  setup do
    @user = User.create!(
      email: "workspace_test_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Workspace Tester"
    )
    @workspace = @user.default_workspace
    @food = @workspace.categories.find_by(name: "Comida")
  end

  test "calculates income, expense and net balance correctly" do
    @workspace.transactions.create!(
      amount: 1500.0,
      currency: "USD",
      transaction_type: :income,
      description: "Salario quincenal",
      occurred_at: Time.current
    )

    @workspace.transactions.create!(
      amount: 100.0,
      currency: "USD",
      transaction_type: :expense,
      description: "Supermercado",
      category: @food,
      occurred_at: Time.current
    )

    assert_equal 1500.0, @workspace.total_income
    assert_equal 100.0, @workspace.total_expense
    assert_equal 1400.0, @workspace.net_balance
  end

  test "converts foreign currency using exchange rate" do
    t = @workspace.transactions.create!(
      amount: 400.0,
      currency: "VES",
      exchange_rate: 40.0,
      transaction_type: :expense,
      description: "Cena en Caracas",
      category: @food,
      occurred_at: Time.current
    )

    assert_equal 10.0, t.amount_in_base_currency
    assert_equal 10.0, @workspace.total_expense
  end
end
