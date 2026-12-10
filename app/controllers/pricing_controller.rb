# frozen_string_literal: true

class PricingController < ApplicationController
  skip_before_action :authenticate_user!, only: [:index]

  def index
    @lifetime_url = ENV["CHECKOUT_LIFETIME_URL"].presence
    @pro_url = ENV["CHECKOUT_PRO_URL"].presence
    @whatsapp_url = ENV["SUPPORT_WHATSAPP_URL"].presence
  end
end
