# frozen_string_literal: true

module Users
  class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    include Devise::Controllers::Rememberable

    def google_oauth2
      @user = User.from_omniauth(request.env["omniauth.auth"])

      if @user.persisted?
        apply_onboarding_preferences!(@user)
        remember_me(@user)
        flash[:notice] = I18n.t("devise.omniauth_callbacks.success", kind: "Google")
        sign_in_and_redirect @user, event: :authentication
      else
        session["devise.google_data"] = request.env["omniauth.auth"].except(:extra)
        redirect_to new_user_registration_url, alert: @user.errors.full_messages.join("\n")
      end
    end

    def failure
      redirect_to root_path, alert: "No se pudo autenticar con Google. Intenta nuevamente."
    end

    private

    def apply_onboarding_preferences!(user)
      prefs = session.delete(:onboarding_prefs)
      return unless prefs.is_a?(Hash)

      workspace = user.default_workspace
      return unless workspace

      updates = {}
      updates[:base_currency] = prefs["base_currency"] if %w[USD VES EUR COP].include?(prefs["base_currency"])
      updates[:name] = "Mi Negocio" if prefs["goal"] == "business"
      workspace.update(updates) if updates.any?
    end
  end
end
