# frozen_string_literal: true

class UsersController < ApplicationController
  skip_before_action :authenticate_user!, only: [:confirm_reset_data]
  skip_before_action :ensure_active_subscription_or_trial!, only: [:confirm_reset_data]

  ALLOWED_AREAS = %w[dashboard transactions categories reports workspaces].freeze

  def update_theme
    theme = params[:theme].to_s.presence_in(%w[cyber_emerald midnight_indigo sunset_gold executive_light]) || "cyber_emerald"
    current_user.update(theme_preference: theme)
    render json: { success: true, theme: theme }
  end

  def complete_onboarding
    area = params[:area].to_s.presence_in(ALLOWED_AREAS) || "dashboard"
    current_user.mark_tutorial_seen!(area)
    render json: { success: true, area: area }
  end

  def reset_onboarding
    current_user.reset_all_tutorials!
    redirect_to root_path, notice: "Tutoriales reiniciados. Verás la guía interactiva al entrar a cada sección."
  end

  def update_profile
    new_name = params[:name].to_s.strip
    if new_name.present?
      current_user.update!(name: new_name)
      redirect_to workspaces_path, notice: "✅ Nombre actualizado a '#{current_user.name}'."
    else
      redirect_to workspaces_path, alert: "Por favor escribe un nombre válido."
    end
  end

  def reset_data
    if ENV["SMTP_ADDRESS"].present?
      token = current_user.signed_id(purpose: :reset_data, expires_in: 30.minutes)
      AccountMailer.reset_data_confirmation(current_user, token).deliver_now

      redirect_to workspaces_path, notice: "📧 Te enviamos un correo a #{current_user.email} para confirmar el reinicio de tus datos (válido por 30 minutos)."
      return
    end

    if params[:confirm_phrase].to_s.strip.upcase == "REINICIAR"
      perform_data_reset!(current_user)
      redirect_to root_path, notice: "✅ Datos reiniciados: todos tus movimientos, gastos fijos, cuotas y sueldo están en cero."
    else
      redirect_to workspaces_path, alert: "Por seguridad, escribe exactamente REINICIAR para confirmar."
    end
  rescue StandardError => e
    Rails.logger.error("Reset data error: #{e.message}")
    redirect_to workspaces_path, alert: "No se pudo completar el reinicio: #{e.message}"
  end

  def confirm_reset_data
    user = User.find_signed(params[:token].to_s, purpose: :reset_data)
    unless user
      redirect_to (user_signed_in? ? workspaces_path : root_path), alert: "El enlace de confirmación expiró o no es válido."
      return
    end

    perform_data_reset!(user)
    redirect_to (user_signed_in? ? root_path : new_user_session_path), notice: "✅ Confirmado: todos tus movimientos, gastos fijos, cuotas y sueldo han sido reiniciados a cero."
  end

  private

  def perform_data_reset!(user)
    ActiveRecord::Base.transaction do
      user.workspaces.find_each do |ws|
        ws.transactions.delete_all
        ws.recurring_expenses.delete_all
        ws.salary_installments.delete_all
        ws.update!(monthly_salary: 0.0)
      end
      user.update!(ai_credits_used: 0)
    end
  end
end
