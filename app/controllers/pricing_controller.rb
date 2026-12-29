# frozen_string_literal: true

class PricingController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index]

  def index
    @setting = PaymentSetting.current
    @rate = ExchangeRateService.fetch_live_ves_rate || ExchangeRateService::DEFAULT_USD_TO_VES
    @lifetime_bs = (@setting.lifetime_price_usd.to_f * @rate).round(2)
    @pro_bs = (@setting.pro_price_usd.to_f * @rate).round(2)
    @extra_workspace_bs = (@setting.extra_workspace_price_usd.to_f * @rate).round(2)

    @lifetime_url = ENV["CHECKOUT_LIFETIME_URL"].presence
    @pro_url = ENV["CHECKOUT_PRO_URL"].presence
    @my_reports = user_signed_in? ? current_user.payment_reports.recent_first.limit(5) : []

    if params[:plan] == "extra_workspace"
      @payment_report = PaymentReport.new(plan_tier: :extra_workspace, payment_method: :pagomovil, currency: "VES", amount_paid: @extra_workspace_bs)
    else
      @payment_report = PaymentReport.new(plan_tier: :lifetime, payment_method: :pagomovil, currency: "VES", amount_paid: @lifetime_bs)
    end
  end
end
