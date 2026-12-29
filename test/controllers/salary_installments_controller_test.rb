# frozen_string_literal: true

require "test_helper"

class SalaryInstallmentsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "sal_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Salary Tester"
    )
    @workspace = @user.default_workspace
    sign_in @user
  end

  test "segments monthly salary across pay dates and tracks cash available now" do
    today = Date.current.day
    past_day = [today - 1, 1].max
    future_day = [today + 2, 31].min

    # If today is 31st, both are <= today; handle both cases cleanly
    post salary_installments_url, params: {
      salary_installment: { label: "Quincena 1", amount: 140.0, pay_day: past_day }
    }
    assert_redirected_to root_path

    post salary_installments_url, params: {
      salary_installment: { label: "Quincena 2", amount: 100.0, pay_day: future_day }
    }
    assert_redirected_to root_path

    @workspace.reload
    assert @workspace.segmented_salary?
    assert_equal 240.0, @workspace.monthly_salary.to_f

    if future_day > today
      assert_equal 140.0, @workspace.salary_received_so_far.to_f
      assert_equal 100.0, @workspace.salary_pending_to_receive.to_f
      assert_equal 140.0, @workspace.cash_available_now.to_f
      assert_equal future_day, @workspace.next_salary_installment.pay_day
    else
      assert_equal 240.0, @workspace.salary_received_so_far.to_f
      assert_equal 0.0, @workspace.salary_pending_to_receive.to_f
    end
  end
end
