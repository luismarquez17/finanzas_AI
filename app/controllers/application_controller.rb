# frozen_string_literal: true

class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?
  helper_method :current_workspace, :available_workspaces, :current_tutorial_area, :should_show_tutorial?, :google_oauth_enabled?

  def google_oauth_enabled?
    ENV["GOOGLE_CLIENT_ID"].present? && ENV["GOOGLE_CLIENT_SECRET"].present?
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

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [:name])
    devise_parameter_sanitizer.permit(:account_update, keys: [:name])
  end
end
