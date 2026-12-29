# frozen_string_literal: true

module Users
  class RegistrationsController < Devise::RegistrationsController
    include Devise::Controllers::Rememberable

    protected

    def sign_up(resource_name, resource)
      remember_me(resource)
      super
    end
  end
end
