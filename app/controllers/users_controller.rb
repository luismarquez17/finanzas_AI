# frozen_string_literal: true

class UsersController < ApplicationController
  def update_theme
    theme = params[:theme].to_s.presence_in(%w[cyber_emerald midnight_indigo sunset_gold executive_light]) || "cyber_emerald"
    current_user.update(theme_preference: theme)
    render json: { success: true, theme: theme }
  end

  def complete_onboarding
    current_user.update(onboarded: true)
    render json: { success: true }
  end

  def reset_onboarding
    current_user.update(onboarded: false)
    redirect_to root_path, notice: "Tutorial reiniciado."
  end
end
