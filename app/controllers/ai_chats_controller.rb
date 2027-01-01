# frozen_string_literal: true

class AiChatsController < ApplicationController
  PRO_DAILY_AI_LIMIT = ENV.fetch("PRO_DAILY_AI_LIMIT", 60).to_i

  def create
    unless current_user.can_use_ai?
      render json: {
        reply: "⚡ Alcanzaste el límite de #{User::FREE_AI_LIMIT} mensajes gratis con Gemini IA durante tu prueba.\n\nPuedes seguir registrando gastos manualmente ilimitadamente, o activar el Plan Pro Mensual (/pricing) para usar IA activa todos los días.",
        intent: "upgrade_required",
        created_count: 0,
        upgrade_url: pricing_path
      }, status: :ok
      return
    end

    if current_user.paid_plan? && !current_user.super_admin?
      daily_key = "ai_daily_usage:#{current_user.id}:#{Date.current}"
      daily_used = Rails.cache.read(daily_key).to_i
      if daily_used >= PRO_DAILY_AI_LIMIT
        render json: {
          reply: "🛡️ Alcanzaste el límite diario de uso justo (#{PRO_DAILY_AI_LIMIT} consultas/documentos hoy). Mañana se reinicia automáticamente.",
          intent: "chat",
          created_count: 0
        }, status: :ok
        return
      end
      Rails.cache.write(daily_key, daily_used + 1, expires_in: 24.hours)
    end

    workspace = current_workspace
    user_message = params[:message].to_s.strip
    image_base64 = nil
    mime_type = "image/jpeg"
    attachment_data_uri = nil

    if params[:image].present?
      if params[:image].size > 4.megabytes
        render json: {
          reply: "⚠️ El archivo pesa más de 4 MB. Por favor sube una foto o PDF más ligero.",
          intent: "chat",
          created_count: 0
        }, status: :ok
        return
      end

      image_data = params[:image].read
      image_base64 = Base64.strict_encode64(image_data)
      mime_type = params[:image].content_type.presence || "image/jpeg"
      attachment_data_uri = "data:#{mime_type};base64,#{image_base64}"
    end

    result = GeminiService.process_message(
      message: user_message,
      workspace: workspace,
      user: current_user,
      image_base64: image_base64,
      mime_type: mime_type,
      attachment_data_uri: attachment_data_uri
    )

    current_user.increment!(:ai_credits_used)

    respond_to do |format|
      format.json do
        render json: {
          reply: result[:reply],
          intent: result[:intent],
          created_count: result[:created_transactions].size,
          remaining_credits: current_user.paid_plan? ? "ilimitado" : current_user.remaining_ai_credits,
          metrics: {
            salary: workspace.monthly_salary,
            total_expense: workspace.total_expense,
            salary_remaining: workspace.salary_remaining,
            daily_allowance: workspace.daily_spend_allowance,
            rate: workspace.active_usd_to_ves_rate
          }
        }
      end
      format.html { redirect_back(fallback_location: root_path, notice: result[:reply]) }
    end
  end
end
