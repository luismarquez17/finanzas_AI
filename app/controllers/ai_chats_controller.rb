# frozen_string_literal: true

class AiChatsController < ApplicationController
  def create
    workspace = current_workspace
    user_message = params[:message].to_s.strip
    image_base64 = nil

    if params[:image].present?
      image_data = params[:image].read
      image_base64 = Base64.strict_encode64(image_data)
    end

    result = GeminiService.process_message(
      message: user_message,
      workspace: workspace,
      user: current_user,
      image_base64: image_base64
    )

    respond_to do |format|
      format.json do
        render json: {
          reply: result[:reply],
          intent: result[:intent],
          created_count: result[:created_transactions].size,
          metrics: {
            salary: workspace.monthly_salary,
            total_expense: workspace.total_expense,
            salary_remaining: workspace.salary_remaining,
            daily_allowance: workspace.daily_spend_allowance,
            rate: workspace.active_usd_to_ves_rate
          }
        }
      end
      format.html { redirect_back(fallback_location: root_path, notice: result[:reply]) }
    end
  end
end
