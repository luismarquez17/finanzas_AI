# frozen_string_literal: true

require "test_helper"

class RecurringExpensesControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "rec_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Recurring Tester"
    )
    @workspace = @user.default_workspace
    @services = @workspace.categories.find_by(name: "Servicios")
    sign_in @user
  end

  test "creates recurring expense and applies it to month in 1 click" do
    post recurring_expenses_url, params: {
      recurring_expense: {
        description: "Internet Fibra",
        amount: 35.0,
        currency: "USD",
        category_id: @services.id,
        day_of_month: 5
      }
    }
    assert_redirected_to recurring_expenses_path(frequency: "monthly")
    item = @workspace.recurring_expenses.last
    assert_not item.applied_this_month?

    post apply_recurring_expense_url(item)
    assert_redirected_to recurring_expenses_path
    assert item.reload.applied_this_month?
    assert_equal 35.0, @workspace.total_expense.to_f
  end
end
