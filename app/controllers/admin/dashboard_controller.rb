# frozen_string_literal: true

module Admin
  class DashboardController < BaseController
    def index
      @setting = PaymentSetting.current
      @pending_reports = PaymentReport.pending.includes(:user).recent_first
      @recent_reports = PaymentReport.where.not(status: :pending).includes(:user).recent_first.limit(15)

      @total_users = User.count
      @free_users = User.free.count
      @lifetime_users = User.lifetime.count
      @pro_users = User.pro.count
      @total_transactions = Transaction.count
      @total_workspaces = Workspace.count
      @total_ai_credits = User.sum(:ai_credits_used)
      @estimated_revenue = (@lifetime_users * @setting.lifetime_price_usd.to_f) + (@pro_users * @setting.pro_price_usd.to_f)

      users_scope = User.order(created_at: :desc)
      if params[:q].present?
        q = "%#{params[:q].to_s.downcase.strip}%"
        users_scope = users_scope.where("LOWER(email) LIKE ? OR LOWER(name) LIKE ?", q, q)
      end
      @users = users_scope.limit(50)
    end
  end
end
