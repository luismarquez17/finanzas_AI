# frozen_string_literal: true

require "net/http"
require "json"

class GeminiService
  def self.api_url
    model = ENV.fetch("GEMINI_MODEL", "gemini-3.5-flash-lite")
    "https://generativelanguage.googleapis.com/v1beta/models/#{model}:generateContent"
  end

  def self.process_message(message:, workspace:, user:, image_base64: nil)
    api_key = ENV["GEMINI_API_KEY"]

    if api_key.present?
      call_gemini_api(api_key: api_key, message: message, workspace: workspace, user: user, image_base64: image_base64)
    else
      # Intelligent fallback parsing when API key is not yet configured in local environment
      local_nlp_fallback(message: message, workspace: workspace, user: user)
    end
  end

  def self.call_gemini_api(api_key:, message:, workspace:, user:, image_base64: nil)
    categories_list = workspace.categories.pluck(:id, :name, :icon).map { |id, n, i| "#{i} #{n} (ID: #{id})" }.join(", ")
    rate = workspace.active_usd_to_ves_rate
    salary = workspace.monthly_salary
    spent = workspace.total_expense
    allowance = workspace.daily_spend_allowance

    system_instruction = <<~PROMPT
      Eres "FinanzasAI Bot", un copiloto financiero inteligente, cálido y analítico para personas y emprendedores.
      Datos del usuario:
      - Nombre: #{user.name}
      - Moneda Base: #{workspace.base_currency}
      - Sueldo/Presupuesto del mes: #{salary} #{workspace.base_currency}
      - Total gastado este mes: #{spent} #{workspace.base_currency}
      - Tasa del día: 1 USD = #{rate} VES
      - Margen diario recomendado para gastar hoy: #{allowance} #{workspace.base_currency}
      - Categorías disponibles: #{categories_list}

      INSTRUCCIONES CLAVE:
      1. Si el usuario reporta transacciones (gastos, compras, pagos, ingresos o sueldos):
         Debes responder ESTRICTAMENTE en formato JSON con la siguiente estructura:
         {
           "intent": "log_transactions",
           "reply": "Mensaje amigable confirmando lo registrado con emojis",
           "transactions": [
             {
               "transaction_type": "expense" | "income",
               "amount": 15.0,
               "currency": "USD" | "VES",
               "exchange_rate": #{rate},
               "description": "Almuerzo con cliente",
               "category_id": <ID numérico de la categoría más adecuada o null>
             }
           ]
         }
      2. Si el usuario hace preguntas, pide consejos, balance o charla de finanzas:
         {
           "intent": "chat",
           "reply": "Respuesta detallada, empática y estratégica con consejos prácticos basados en sus números actuales.",
           "transactions": []
         }
    PROMPT

    uri = URI("#{api_url}?key=#{api_key}")
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.open_timeout = 10
    http.read_timeout = 15

    parts = []
    if image_base64.present?
      parts << {
        inline_data: {
          mime_type: "image/jpeg",
          data: image_base64
        }
      }
    end
    parts << { text: message.presence || "Analiza esta factura o recibo y extrae los gastos." }

    body = {
      system_instruction: {
        parts: [{ text: system_instruction }]
      },
      contents: [{
        parts: parts
      }],
      generationConfig: {
        response_mime_type: "application/json"
      }
    }

    req = Net::HTTP::Post.new(uri)
    req["Content-Type"] = "application/json"
    req.body = body.to_json

    res = http.request(req)
    if res.is_a?(Net::HTTPSuccess)
      data = JSON.parse(res.body)
      text_response = data.dig("candidates", 0, "content", "parts", 0, "text")
      parsed_json = JSON.parse(text_response)
      execute_extracted_transactions(parsed_json, workspace)
    else
      local_nlp_fallback(message: message, workspace: workspace, user: user)
    end
  rescue StandardError => e
    Rails.logger.error("Gemini API call error: #{e.message}")
    local_nlp_fallback(message: message, workspace: workspace, user: user)
  end

  def self.local_nlp_fallback(message:, workspace:, user:)
    rate = workspace.active_usd_to_ves_rate
    text = message.to_s.strip.downcase

    # Check for question / balance inquiry
    normalized = text.tr("áéíóúÁÉÍÓÚ", "aeiouaeiou")

    # Check for question / balance inquiry
    if normalized.match?(/cuanto|balance|saldo|consejo|como voy|sueldo|presupuesto/i)
      salary = workspace.monthly_salary
      spent = workspace.total_expense
      rem = workspace.salary_remaining
      allowance = workspace.daily_spend_allowance
      
      reply = "📊 **Resumen Financiero del Mes**:\n\n"
      reply += "• **Sueldo Base**: $#{salary}\n" if salary.positive?
      reply += "• **Gastos Acumulados**: $#{spent} (≈ #{(spent * rate).round(2)} Bs)\n"
      reply += "• **Disponible Real**: $#{rem} (≈ #{(rem * rate).round(2)} Bs)\n"
      reply += "• **Gasto Diario Sugerido**: $#{allowance}/día para no excederte.\n\n"
      reply += rem.positive? ? "💡 *¡Vas a buen ritmo! Prioriza tus gastos fijos y mantén un margen de ahorro.*" : "⚠️ *Cuidado: has consumido el total de tu sueldo base este mes.*"

      return {
        intent: "chat",
        reply: reply,
        created_transactions: []
      }
    end

    # Split compound phrases separated by ' y ', commas, semicolons or newlines
    chunks = text.split(/\s+y\s+|[,;\n]+/).map(&:strip).reject(&:blank?)
    created = []

    chunks.each do |chunk|
      is_income = chunk.match?(/cobr[eé]|ingres[eé]|salario|sueldo/i)

      # Extract amount (e.g. 15, 15.5, 200, $15)
      amt_match = chunk.match(/(\d+(?:[.,]\d+)?)/)
      next unless amt_match

      num = amt_match[1].tr(",", ".").to_f
      next if num <= 0

      curr = chunk.match?(/bs|ves|boliv/i) ? "VES" : "USD"

      # Clean description by removing amount, currency words and common action verbs
      clean_desc = chunk.gsub(/(\d+(?:[.,]\d+)?)/, "")
                        .gsub(/\$|usd|dolares|dólares|bs|ves|bolivares|bolívares/i, "")
                        .gsub(/\b(gast[eé]|compr[eé]|pagu[eé]|cobr[eé]|ingres[eé]|en|de|por|un|una|unos|unas)\b/i, "")
                        .strip
                        .humanize

      desc = clean_desc.presence || (is_income ? "Ingreso registrado" : "Gasto registrado")

      # Match category
      category = nil
      workspace.categories.each do |cat|
        if desc.downcase.include?(cat.name.downcase) || cat.name.downcase.include?(desc.downcase)
          category = cat
          break
        end
      end
      category ||= workspace.categories.first

        t = workspace.transactions.create(
          amount: num,
          currency: curr,
          exchange_rate: (curr == "VES" ? rate : 1.0),
          transaction_type: is_income ? :income : :expense,
          description: desc,
          category: category,
          source: :text_ai,
          occurred_at: Time.current
        )
        created << t if t.persisted?
      end

    if created.any?
      summary_text = created.map { |t| "• **#{t.expense? ? '-' : '+'}#{t.amount} #{t.currency}** en *#{t.description}* (#{t.category&.icon} #{t.category&.name})" }.join("\n")
      {
        intent: "log_transactions",
        reply: "✅ ¡Registrado con éxito!\n\n#{summary_text}\n\nBalance actualizado al instante.",
        created_transactions: created
      }
    else
      {
        intent: "chat",
        reply: "Hola #{user.name}! 🤖 Puedes decirme cosas como:\n- *\"Gasté 15$ en hamburguesas y 200 bs en taxi\"*\n- *\"Cobré 450$ de sueldo quincenal\"*\n- *\"¿Cuánto me queda para gastar hoy?\"*",
        created_transactions: []
      }
    end
  end

  def self.execute_extracted_transactions(parsed_json, workspace)
    created = []
    transactions_data = parsed_json["transactions"] || []

    transactions_data.each do |t_data|
      amt = t_data["amount"].to_f
      next if amt <= 0

      curr = t_data["currency"].presence || workspace.base_currency
      rate = t_data["exchange_rate"].presence || workspace.active_usd_to_ves_rate
      t_type = t_data["transaction_type"] == "income" ? :income : :expense
      cat_id = t_data["category_id"]

      category = workspace.categories.find_by(id: cat_id) || workspace.categories.first

      t = workspace.transactions.create(
        amount: amt,
        currency: curr,
        exchange_rate: (curr == "VES" ? rate : 1.0),
        transaction_type: t_type,
        description: t_data["description"].presence || "Registro IA",
        category: category,
        source: :text_ai,
        occurred_at: Time.current
      )
      created << t if t.persisted?
    end

    {
      intent: parsed_json["intent"] || "log_transactions",
      reply: parsed_json["reply"] || "Transacciones registradas correctamente.",
      created_transactions: created
    }
  end
end
