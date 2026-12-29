# frozen_string_literal: true

class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  before_action :ensure_active_subscription_or_trial!
  before_action :configure_permitted_parameters, if: :devise_controller?
  helper_method :current_workspace, :available_workspaces, :current_tutorial_area, :should_show_tutorial?, :google_oauth_enabled?, :support_whatsapp_url, :active_notifications

  def google_oauth_enabled?
    ENV["GOOGLE_CLIENT_ID"].present? && ENV["GOOGLE_CLIENT_SECRET"].present?
  end

  def support_whatsapp_url(custom_text = nil)
    return ENV["SUPPORT_WHATSAPP_URL"] if custom_text.blank? && ENV["SUPPORT_WHATSAPP_URL"].present?

    number = PaymentSetting.current.whatsapp_clean_number
    msg = custom_text.presence || (current_user ? "Hola! Necesito ayuda con FinanzasAI (mi correo es #{current_user.email})." : "Hola! Tengo una duda sobre FinanzasAI.")
    "https://wa.me/#{number}?text=#{ERB::Util.url_encode(msg)}"
  rescue StandardError
    "#"
  end

  def current_workspace
    return nil unless current_user

    @current_workspace ||= begin
      if session[:workspace_id].present?
        current_user.workspaces.find_by(id: session[:workspace_id]) || current_user.default_workspace
      else
        current_user.default_workspace
      end
    end
  end

  def available_workspaces
    return [] unless current_user

    @available_workspaces ||= current_user.workspaces.order(:name)
  end

  def active_notifications
    return [] unless current_user && current_workspace

    @active_notifications ||= NotificationFeedService.for_user(current_user, current_workspace)
  end

  def current_tutorial_area
    case controller_name
    when "dashboard"    then "dashboard"
    when "transactions" then action_name == "index" ? "transactions" : nil
    when "categories"   then action_name == "index" ? "categories" : nil
    when "reports"      then "reports"
    when "workspaces"   then action_name == "index" ? "workspaces" : nil
    else nil
    end
  end

  def should_show_tutorial?
    return false unless current_user && current_tutorial_area

    !current_user.tutorial_seen?(current_tutorial_area)
  end

  protected

  def ensure_active_subscription_or_trial!
    return unless current_user
    return if devise_controller?
    return if controller_name.in?(%w[pricing payment_reports pages pwa])
    return if controller_path.start_with?("admin/", "webhooks/")
    return if current_user.super_admin? || current_user.paid_plan? || current_user.trial_active?

    redirect_to pricing_path, alert: "Tu prueba gratuita de #{User::TRIAL_DAYS} días ha finalizado. Activa el Plan Pro Mensual para continuar usando FinanzasAI."
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
