# frozen_string_literal: true

require "test_helper"

class AdminAndPaymentsTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @admin = User.create!(
      email: "admin_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Admin",
      admin: true
    )
    @customer = User.create!(
      email: "cliente_#{SecureRandom.hex(4)}@finanzas.ai",
      password: "password123",
      name: "Cliente"
    )
  end

  test "non-admin cannot access admin panel" do
    sign_in @customer
    get admin_root_url
    assert_redirected_to root_path
  end

  test "customer submits payment report and admin approves it in 1 click" do
    sign_in @customer
    post payment_reports_url, params: {
      payment_report: {
        plan_tier: "lifetime",
        payment_method: "pagomovil",
        currency: "VES",
        amount_paid: 4800.0,
        reference_number: "998877"
      }
    }
    assert_redirected_to pricing_path
    report = @customer.payment_reports.last
    assert report.pending?

    sign_in @admin
    get admin_root_url
    assert_response :success
    assert_includes response.body, "998877"

    patch approve_admin_payment_report_url(report)
    assert_redirected_to admin_root_path
    assert report.reload.approved?
    assert @customer.reload.lifetime?
  end

  test "admin updates payment settings for pagomovil and binance" do
    sign_in @admin
    patch admin_payment_setting_url, params: {
      payment_setting: {
        pagomovil_bank: "Banesco",
        pagomovil_id: "V-12345678",
        pagomovil_phone: "0424-6208725",
        binance_pay_id: "123456789",
        whatsapp_number: "584246208725"
      }
    }
    assert_redirected_to admin_root_path
    assert_equal "Banesco", PaymentSetting.current.pagomovil_bank
    assert_equal "123456789", PaymentSetting.current.binance_pay_id
  end
end
