# frozen_string_literal: true

module Webhooks
  class PaymentsController < ApplicationController
    skip_before_action :authenticate_user!
    skip_before_action :verify_authenticity_token
    before_action :verify_webhook_secret!

    # POST /webhooks/payments
    # Acepta payloads JSON de Stripe, LemonSqueezy, Hotmart o n8n:
    # { "email": "cliente@gmail.com", "plan_tier": "pro" }
    def create
      email = extract_email
      plan = extract_plan_tier

      if email.blank?
        render json: { error: "Email requerido en el payload" }, status: :unprocessable_entity
        return
      end

      user = User.find_by("LOWER(email) = ?", email.downcase.strip)
      unless user
        render json: { error: "Usuario no encontrado para #{email}" }, status: :not_found
        return
      end

      if plan == "extra_workspace"
        user.increment!(:extra_workspaces_limit, 1)
        render json: { success: true, email: user.email, extra_workspaces_limit: user.extra_workspaces_limit }, status: :ok
      elsif plan == "pro"
        user.activate_pro_month!
        render json: { success: true, email: user.email, plan_tier: user.plan_tier, pro_expires_at: user.pro_expires_at }, status: :ok
      else
        user.update!(plan_tier: plan)
        render json: { success: true, email: user.email, plan_tier: user.plan_tier }, status: :ok
      end
    end

    private

    def verify_webhook_secret!
      expected_secret = ENV["PAYMENT_WEBHOOK_SECRET"].to_s
      if expected_secret.blank?
        render json: { error: "PAYMENT_WEBHOOK_SECRET no configurado en el servidor" }, status: :service_unavailable
        return
      end

      provided = request.headers["X-Webhook-Secret"].presence ||
                 request.headers["X-Signature"].presence ||
                 bearer_token

      unless provided.present? && ActiveSupport::SecurityUtils.secure_compare(provided.to_s, expected_secret)
        render json: { error: "Firma secreta inválida" }, status: :unauthorized
      end
    end

    def bearer_token
      auth = request.headers["Authorization"].to_s
      auth.start_with?("Bearer ") ? auth.delete_prefix("Bearer ").strip : nil
    end

    def extract_email
      params[:email].presence ||
        params.dig(:data, :attributes, :user_email).presence ||
        params.dig(:data, :object, :customer_email).presence ||
        params.dig(:buyer, :email).presence
    end

    def extract_plan_tier
      raw = params[:plan_tier].presence || params[:plan].presence || "pro"
      %w[pro free extra_workspace].include?(raw.to_s) ? raw.to_s : "pro"
    end
  end
end
