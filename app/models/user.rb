# frozen_string_literal: true

class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :omniauthable, omniauth_providers: %i[google_oauth2]

  enum :plan_tier, { free: 0, lifetime: 1, pro: 2 }, default: :free

  has_many :workspaces, dependent: :destroy
  has_many :categories, through: :workspaces
  has_many :transactions, through: :workspaces
  has_many :payment_reports, dependent: :destroy

  after_create :provision_default_workspace

  DEFAULT_CATEGORIES = [
    { name: "Comida",     icon: "🍔", color: "#EF4444", monthly_budget: 300.0 },
    { name: "Transporte", icon: "🚗", color: "#F59E0B", monthly_budget: 100.0 },
    { name: "Hogar",      icon: "🏠", color: "#3B82F6", monthly_budget: 400.0 },
    { name: "Salud",      icon: "💊", color: "#10B981", monthly_budget: 80.0 },
    { name: "Ocio",       icon: "🎬", color: "#8B5CF6", monthly_budget: 100.0 },
    { name: "Servicios",  icon: "💡", color: "#06B6D4", monthly_budget: 120.0 },
    { name: "Compras",    icon: "🛍️", color: "#EC4899", monthly_budget: 150.0 },
    { name: "Otros",      icon: "📦", color: "#6B7280", monthly_budget: 50.0 }
  ].freeze

  def self.from_omniauth(auth)
    user = find_by(google_uid: auth.uid) || find_by(email: auth.info.email) || new

    user.email = auth.info.email
    user.name = auth.info.name.presence || auth.info.email.split("@").first.humanize
    user.google_uid = auth.uid
    user.password = Devise.friendly_token[0, 20] if user.new_record?

    # Token updates
    user.google_access_token = auth.credentials.token
    user.google_refresh_token = auth.credentials.refresh_token if auth.credentials.refresh_token.present?
    user.google_token_expires_at = Time.at(auth.credentials.expires_at) if auth.credentials.expires_at.present?

    user.save!
    user
  end

  def default_workspace
    workspaces.find_by(name: "Personal") || workspaces.first
  end

  def google_token_valid?
    google_access_token.present? && google_token_expires_at.present? && google_token_expires_at > Time.current
  end

  def refresh_google_token_if_needed!
    return google_access_token if google_token_valid?
    return nil unless google_refresh_token.present?

    require "googleauth"
    client_id = ENV["GOOGLE_CLIENT_ID"]
    client_secret = ENV["GOOGLE_CLIENT_SECRET"]
    return nil unless client_id.present? && client_secret.present?

    client = Signet::OAuth2::Client.new(
      token_credential_uri: "https://oauth2.googleapis.com/token",
      client_id: client_id,
      client_secret: client_secret,
      refresh_token: google_refresh_token
    )
    new_token = client.fetch_access_token!
    update!(
      google_access_token: new_token["access_token"],
      google_token_expires_at: Time.current + new_token["expires_in"].to_i.seconds
    )
    google_access_token
  rescue StandardError => e
    Rails.logger.error("Failed to refresh Google token for User #{id}: #{e.message}")
    nil
  end

  FREE_AI_LIMIT = 15
  TRIAL_DAYS = 15

  def trial_ends_at
    (created_at || Time.current) + TRIAL_DAYS.days
  end

  def trial_days_remaining
    return 0 unless free? && created_at.present?

    [(trial_ends_at.to_date - Date.current).to_i, 0].max
  end

  def trial_active?
    free? && (created_at.blank? || Time.current <= trial_ends_at)
  end

  def trial_expired?
    free? && !trial_active?
  end

  def has_google_credentials?
    google_access_token.present? || google_refresh_token.present?
  end

  def paid_plan?
    lifetime? || (pro? && (pro_expires_at.nil? || Time.current <= pro_expires_at))
  end

  def activate_pro_month!(months: 1)
    base_time = pro_expires_at.present? && pro_expires_at > Time.current ? pro_expires_at : Time.current
    update!(plan_tier: :pro, pro_expires_at: base_time + months.months)
  end

  def super_admin?
    admin? || email.casecmp?(ENV.fetch("ADMIN_EMAIL", "luismarquezocando2006@gmail.com"))
  end

  def can_use_ai?
    paid_plan? || ai_credits_used < FREE_AI_LIMIT
  end

  def remaining_ai_credits
    return Float::INFINITY if paid_plan?

    [FREE_AI_LIMIT - ai_credits_used, 0].max
  end

  def can_sync_sheets?
    paid_plan?
  end

  def max_workspaces_count
    1 + extra_workspaces_limit.to_i
  end

  def remaining_workspace_slots
    [max_workspaces_count - workspaces.count, 0].max
  end

  def can_create_workspace?
    workspaces.count < max_workspaces_count
  end

  def tutorial_seen?(area)
    key = area.to_s
    return true if key == "dashboard" && onboarded?

    (seen_tutorials || {})[key] == true
  end

  def mark_tutorial_seen!(area)
    key = area.to_s
    updated = (seen_tutorials || {}).merge(key => true)
    attrs = { seen_tutorials: updated }
    attrs[:onboarded] = true if key == "dashboard"
    update!(attrs)
  end

  def reset_all_tutorials!
    update!(onboarded: false, seen_tutorials: {})
  end

  private

  def provision_default_workspace
    workspace = workspaces.create!(
      name: "Personal",
      base_currency: "USD",
      auto_sync_sheets: true
    )

    DEFAULT_CATEGORIES.each do |cat|
      workspace.categories.create!(cat)
    end
  end
end
