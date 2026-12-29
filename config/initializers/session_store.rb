# frozen_string_literal: true

# Mantiene la sesión iniciada hasta por 1 año en navegadores y PWAs instaladas
# sin consumir recursos del servidor (cookie firmada).
Rails.application.config.session_store :cookie_store,
                                       key: "_finanzas_ai_session",
                                       expire_after: 1.year,
                                       same_site: :lax
