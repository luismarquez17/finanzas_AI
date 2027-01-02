# frozen_string_literal: true

class PwaController < ApplicationController
  skip_before_action :authenticate_user!
  layout false

  def manifest
    render json: {
      name: "FinanzasAI",
      short_name: "FinanzasAI",
      description: "Control financiero inteligente con IA, lectura de facturas y reportes en Excel y PDF",
      start_url: "/",
      display: "standalone",
      background_color: "#0F172A",
      theme_color: "#0F172A",
      orientation: "portrait",
      icons: [
        {
          src: "/icons/icon-192.png",
          sizes: "192x192",
          type: "image/png",
          purpose: "any maskable"
        },
        {
          src: "/icons/icon-512.png",
          sizes: "512x512",
          type: "image/png",
          purpose: "any maskable"
        }
      ]
    }
  end

  def service_worker
    render file: Rails.root.join("public/service-worker.js"), content_type: "application/javascript"
  end
end
