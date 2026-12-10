# frozen_string_literal: true

class UsersController < ApplicationController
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
end
