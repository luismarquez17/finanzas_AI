# frozen_string_literal: true

class PaymentReport < ApplicationRecord
  belongs_to :user

  enum :plan_tier, { lifetime: 1, pro: 2, extra_workspace: 3 }, default: :pro
  enum :payment_method, { pagomovil: 0, binance: 1 }, default: :pagomovil
  enum :status, { pending: 0, approved: 1, rejected: 2 }, default: :pending

  validates :reference_number, presence: true
  validates :amount_paid, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true

  scope :recent_first, -> { order(created_at: :desc) }

  after_create_commit :broadcast_to_admin

  def approve!
    transaction do
      update!(status: :approved, reviewed_at: Time.current)
      if extra_workspace?
        user.increment!(:extra_workspaces_limit, 1)
      elsif pro?
        user.activate_pro_month!
      else
        user.update!(plan_tier: plan_tier)
      end
    end
  end

  def plan_label
    extra_workspace? ? "ESPACIO EXTRA (+1)" : plan_tier.upcase
  end

  def reject!
    update!(status: :rejected, reviewed_at: Time.current)
  end

  private

  def broadcast_to_admin
    broadcast_prepend_to(
      "admin_payment_notifications",
      target: "admin_payment_reports_list",
      partial: "admin/payment_reports/payment_report",
      locals: { report: self }
    )

    broadcast_replace_to(
      "admin_payment_notifications",
      target: "admin_pending_badge",
      partial: "admin/payment_reports/pending_badge",
      locals: { count: PaymentReport.pending.count }
    )
  rescue StandardError => e
    Rails.logger.warn("Admin broadcast skipped: #{e.message}")
  end
end
