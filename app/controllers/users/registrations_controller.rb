# frozen_string_literal: true

module Users
  class RegistrationsController < Devise::RegistrationsController
    include Devise::Controllers::Rememberable

    protected

    def sign_up(resource_name, resource)
      apply_onboarding_preferences!(resource)
      remember_me(resource)
      super
    end

    private

    def apply_onboarding_preferences!(user)
      prefs = session.delete(:onboarding_prefs)
      return unless prefs.is_a?(Hash)

      workspace = user.default_workspace
      return unless workspace

      updates = {}
      if %w[USD VES EUR COP].include?(prefs["base_currency"])
        updates[:base_currency] = prefs["base_currency"]
      end
      updates[:name] = "Mi Negocio" if prefs["goal"] == "business"
      workspace.update(updates) if updates.any?
    end
  end
end
