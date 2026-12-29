# frozen_string_literal: true

module Admin
  class UsersController < BaseController
    def update_plan
      user = User.find(params[:id])
      new_plan = params[:plan_tier].to_s.presence_in(%w[free lifetime pro]) || "free"
      if new_plan == "pro"
        user.activate_pro_month!
      else
        user.update!(plan_tier: new_plan, pro_expires_at: nil)
      end
      redirect_to admin_root_path, notice: "Plan de #{user.email} actualizado a #{new_plan.upcase}."
    end
  end
end
