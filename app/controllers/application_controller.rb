# frozen_string_literal: true

class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  helper_method :current_workspace, :available_workspaces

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
end
