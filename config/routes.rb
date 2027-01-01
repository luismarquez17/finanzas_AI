# frozen_string_literal: true

Rails.application.routes.draw do
  devise_for :users, controllers: {
    omniauth_callbacks: "users/omniauth_callbacks",
    registrations: "users/registrations"
  }

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # PWA endpoints
  get "manifest.json" => "pwa#manifest", as: :pwa_manifest
  get "service-worker.js" => "pwa#service_worker", as: :pwa_service_worker

  # Public pages (Landing, Pricing & Legal for Google OAuth verification)
  get "welcome", to: "pages#landing", as: :landing
  post "onboarding_preferences", to: "pages#save_preferences", as: :onboarding_preferences
  get "privacy", to: "pages#privacy", as: :privacy
  get "terms",   to: "pages#terms",   as: :terms
  get "pricing", to: "pricing#index", as: :pricing
  resources :payment_reports, only: [:create]

  # Super Admin Panel
  namespace :admin do
    root to: "dashboard#index"
    resources :payment_reports, only: [] do
      member do
        patch :approve
        patch :reject
      end
    end
    resource :payment_setting, only: [:update]
    resources :users, only: [] do
      patch :update_plan, on: :member
    end
  end

  # Payment Webhooks (Stripe / LemonSqueezy / Hotmart / n8n)
  namespace :webhooks do
    post "payments", to: "payments#create"
  end

  # App routes
  authenticated :user do
    root to: "dashboard#index", as: :authenticated_root
  end

  unauthenticated do
    root to: "pages#landing"
  end

  resources :workspaces do
    post :switch, on: :member
    collection do
      post :update_salary
      post :refresh_rate
      post :connect_sheet
      post :sync_sheets
    end
  end

  resources :categories
  resources :transactions
  resources :salary_installments, only: %i[create destroy]
  resources :commitments, only: %i[index create destroy] do
    post :pay, on: :member
    post :add_charge, on: :member
  end
  resources :recurring_expenses, only: %i[index create destroy] do
    post :apply, on: :member
  end
  resources :reports, only: [:index]

  # AI Chat & Copilot
  resource :ai_chat, only: [:create]

  # User preferences & Onboarding
  post "users/update_theme", to: "users#update_theme"
  post "users/toggle_notifications", to: "users#toggle_notifications"
  patch "users/update_profile", to: "users#update_profile"
  post "users/reset_data", to: "users#reset_data"
  post "users/complete_onboarding", to: "users#complete_onboarding"
  post "users/reset_onboarding", to: "users#reset_onboarding"
end
