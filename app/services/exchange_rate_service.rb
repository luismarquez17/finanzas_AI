# frozen_string_literal: true

require "net/http"
require "json"

class ExchangeRateService
  DEFAULT_USD_TO_VES = 53.0

  def self.usd_to_ves_rate(workspace)
    rate_record = workspace.exchange_rates.find_by(from_currency: "USD", to_currency: "VES")
    
    # If updated in the last 6 hours, reuse
    if rate_record&.updated_at && rate_record.updated_at > 6.hours.ago
      return rate_record.rate.to_f
    end

    # Fetch live rate or fallback
    live_rate = fetch_live_ves_rate
    rate_value = live_rate || rate_record&.rate&.to_f || DEFAULT_USD_TO_VES

    if rate_record
      rate_record.update(rate: rate_value, rate_label: "Oficial BCV")
    else
      workspace.exchange_rates.create(
        from_currency: "USD",
        to_currency: "VES",
        rate: rate_value,
        rate_label: "Oficial BCV"
      )
    end

    workspace.update_column(:currency_rate_updated_at, Time.current)
    rate_value
  rescue StandardError => e
    Rails.logger.warn("ExchangeRateService error: #{e.message}")
    rate_record&.rate&.to_f || DEFAULT_USD_TO_VES
  end

  def self.fetch_live_ves_rate
    # DolarApi official rate endpoint
    uri = URI("https://ve.dolarapi.com/v1/dolares/oficial")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 2
    http.read_timeout = 2

    response = http.get(uri.request_uri)
    if response.is_a?(Net::HTTPSuccess)
      data = JSON.parse(response.body)
      return data["promedio"].to_f if data["promedio"].present? && data["promedio"].to_f.positive?
    end
    nil
  rescue StandardError
    nil
  end
end
