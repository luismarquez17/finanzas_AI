# frozen_string_literal: true

module Admin
  class UsersController < BaseController
    def update_plan
      user = User.find(params[:id])
      new_plan = params[:plan_tier].to_s.presence_in(%w[free lifetime pro]) || "free"
      user.update!(plan_tier: new_plan)
      redirect_to admin_root_path, notice: "Plan de #{user.email} actualizado a #{new_plan.upcase}."
    end
  end
end
