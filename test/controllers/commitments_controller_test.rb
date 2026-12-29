# frozen_string_literal: true

require "test_helper"

class CommitmentsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.create!(
      email: "commit_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Commit Tester"
    )
    @workspace = @user.default_workspace
    sign_in @user
  end

  test "ranks commitments mathematically and shows wait-for-payday motivational alert" do
    today = Date.current.day
    past_day = [today - 1, 1].max
    future_day = [today + 2, 31].min

    @workspace.salary_installments.create!(label: "Quincena 1", amount: 100.0, pay_day: past_day)
    if future_day > today
      @workspace.salary_installments.create!(label: "Quincena 2", amount: 150.0, pay_day: future_day)
    end

    # Commitment 1: urgent due soon + interest
    post commitments_url, params: {
      financial_commitment: {
        title: "Tarjeta con interés",
        total_amount: 120.0,
        currency: "USD",
        priority: "urgent",
        interest_rate: 8.0,
        due_date: Date.current + 3.days
      }
    }
    assert_redirected_to commitments_path

    # Commitment 2: normal no interest
    post commitments_url, params: {
      financial_commitment: {
        title: "Préstamo amigo",
        total_amount: 50.0,
        currency: "USD",
        priority: "normal",
        interest_rate: 0.0
      }
    }
    assert_redirected_to commitments_path

    plan = CommitmentPlannerService.analyze(@workspace)
    assert_equal "Tarjeta con interés", plan[:ranked_plan].first[:commitment].title

    if future_day > today
      assert_equal :wait, plan[:alert_banner][:tone]
    end

    get commitments_url
    assert_response :success
    assert_includes response.body, "Tarjeta con interés"
  end

  test "applies 1-click payment and logs expense transaction" do
    @workspace.update!(monthly_salary: 300.0)
    c = @workspace.financial_commitments.create!(title: "Mecánico", total_amount: 80.0, currency: "USD")

    post pay_commitment_url(c), params: { payment_amount: 80.0 }
    assert_redirected_to commitments_path
    assert c.reload.paid?
    assert_equal 80.0, @workspace.total_expense.to_f
  end
end
