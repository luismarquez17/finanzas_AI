# frozen_string_literal: true

Rails.application.routes.draw do
  devise_for :users, controllers: {
    omniauth_callbacks: "users/omniauth_callbacks"
  }

  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # PWA endpoints
  get "manifest.json" => "pwa#manifest", as: :pwa_manifest
  get "service-worker.js" => "pwa#service_worker", as: :pwa_service_worker

  # App routes
  root to: "dashboard#index"

  resources :workspaces do
    post :switch, on: :member
  end

  resources :categories
  resources :transactions
  resources :exchange_rates
end
