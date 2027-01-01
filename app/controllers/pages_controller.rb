# frozen_string_literal: true

class PagesController < ApplicationController
  skip_before_action :authenticate_user!

  def landing
    redirect_to authenticated_root_path if user_signed_in?
    @rate = ExchangeRateService.fetch_live_ves_rate || ExchangeRateService::DEFAULT_USD_TO_VES
  end

  def save_preferences
    session[:onboarding_prefs] = {
      "goal" => params[:goal].to_s.presence_in(%w[salary debts business sheets]) || "salary",
      "income_type" => params[:income_type].to_s.presence_in(%w[single installments variable]) || "installments",
      "base_currency" => params[:base_currency].to_s.presence_in(%w[USD VES EUR COP]) || "USD"
    }
    render json: { success: true, prefs: session[:onboarding_prefs] }
  end

  def privacy; end

  def terms; end
end
