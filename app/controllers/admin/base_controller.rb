# frozen_string_literal: true

module Admin
  class BaseController < ApplicationController
    before_action :require_super_admin!

    private

    def require_super_admin!
      return if current_user&.super_admin?

      redirect_to root_path, alert: "No tienes permisos para acceder al panel de administración."
    end
  end
end
