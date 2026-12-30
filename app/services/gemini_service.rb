# frozen_string_literal: true

require "net/http"
require "json"

class GeminiService
  CATEGORY_KEYWORDS = {
    "Comida" => %w[comida almuerzo cena desayuno cafe café pizza hamburguesa perro panaderia panadería mercado super súper supermercado bodega pollo carne arroz pasta helado dulce refresco bebida agua empanada arepa],
    "Transporte" => %w[taxi uber yummy ridery gasolina pasaje metro bus autobus autobús camionetica pasajes peaje estacionamiento repuesto caucho aceite moto carro],
    "Hogar" => %w[alquiler renta condominio casa hogar limpieza jabon jabón detergente reparacion reparación mueble ferreteria ferretería gas bombona],
    "Salud" => %w[farmacia medicina pastilla doctor medico médico consulta clinica clínica laboratorio examen odontologo odontólogo lentes salud],
    "Ocio" => %w[cine netflix spotify salida fiesta bar cerveza disco juego videojuego parque paseo viaje playa],
    "Servicios" => %w[luz electricidad agua internet fibra wifi telefono teléfono saldo recarga movistar digitel movilnet cable tv suscripcion suscripción],
    "Compras" => %w[ropa zapato zapatos camisa pantalon pantalón tienda amazon shein regalo perfume maquillaje peluqueria peluquería barberia barbería]
  }.freeze

  def self.api_url
    model = ENV.fetch("GEMINI_MODEL", "gemini-2.5-flash")
    "https://generativelanguage.googleapis.com/v1beta/models/#{model}:generateContent"
  end

  def self.process_message(message:, workspace:, user:, image_base64: nil, mime_type: "image/jpeg", attachment_data_uri: nil)
    api_key = ENV["GEMINI_API_KEY"]

    # 1. Las imágenes/documentos/facturas siempre requieren visión de Gemini
    if image_base64.present? && api_key.present?
      return call_gemini_api(
        api_key: api_key,
        message: message,
        workspace: workspace,
        user: user,
        image_base64: image_base64,
        mime_type: mime_type,
        attachment_data_uri: attachment_data_uri
      )
    end

    # 2. Modo ahorro: intentar primero con el motor local ($0) para comandos y consultas claras
    unless ENV["GEMINI_ALWAYS_USE_API"] == "true"
      local_result = try_local_nlp(message: message, workspace: workspace, user: user)
      return local_result if local_result[:handled]
    end

    # 3. Si es una frase compleja o abierta y hay API Key, delegar a Gemini Flash
    if api_key.present?
      call_gemini_api(api_key: api_key, message: message, workspace: workspace, user: user, image_base64: image_base64)
    else
      default_help_response(user)
    end
  end

  def self.call_gemini_api(api_key:, message:, workspace:, user:, image_base64: nil, mime_type: "image/jpeg", attachment_data_uri: nil)
    categories_list = workspace.categories.pluck(:id, :name, :icon).map { |id, n, i| "#{i} #{n} (ID: #{id})" }.join(", ")
    rate = workspace.active_usd_to_ves_rate
    salary = workspace.monthly_salary
    received = workspace.salary_received_so_far
    pending = workspace.salary_pending_to_receive
    next_inst = workspace.next_salary_installment
    spent = workspace.total_expense
    cash_now = workspace.cash_available_now
    allowance = workspace.daily_spend_allowance

    system_instruction = <<~PROMPT
      Eres "FinanzasAI Bot", un copiloto financiero experto en lectura de documentos (facturas fiscales, tickets POS, recibos, cheques, capturas de Pago Móvil, Zelle, Binance Pay, transferencias bancarias y notas de entrega).
      Datos del usuario:
      - Nombre: #{user.name}
      - Moneda Base: #{workspace.base_currency}
      - Sueldo mensual total: #{salary} #{workspace.base_currency}
      - Sueldo ya cobrado hasta hoy: #{received} #{workspace.base_currency}
      - Sueldo pendiente por caer: #{pending} #{workspace.base_currency}#{next_inst ? " (próximo cobro: $#{next_inst.amount} el día #{next_inst.pay_day})" : ""}
      - Total gastado este mes: #{spent} #{workspace.base_currency}
      - Disponible en mano HOY: #{cash_now} #{workspace.base_currency}
      - Tasa del día: 1 USD = #{rate} VES
      - Margen diario recomendado para gastar hoy: #{allowance} #{workspace.base_currency}
      - Categorías disponibles: #{categories_list}
      - Fecha de hoy: #{Date.current.iso8601}

      INSTRUCCIONES CLAVE PARA DOCUMENTOS Y MENSAJES:
      1. Si el usuario sube una imagen/PDF de factura, recibo, ticket, cheque o captura de pago, o reporta transacciones en texto:
         - Extrae el **TOTAL FINAL** real pagado o recibido (NO confundas subtotal, base imponible o IVA por separado con el total).
         - Identifica la moneda exacta: "USD", "VES" (si dice Bs, Bs.D, Bs.S o Bolívares), "EUR" o "COP".
         - Determina si es "expense" (factura pagada, compra, recibo, pago enviado) o "income" (cheque recibido a favor del usuario, depósito recibido, nómina, pago entrante).
         - Redacta una "description" clara y profesional con: Comercio/Emisor + concepto resumido + Nro. de factura/cheque/referencia si es visible (ej. "Farmatodo — Medicinas (Fact. #004218)", "Pago Móvil a Carlos — Almuerzo (Ref. 482910)").
         - Si el documento muestra claramente una fecha válida (YYYY-MM-DD), inclúyela en "occurred_at"; si no es legible, usa "#{Date.current.iso8601}".
         - Elige el "category_id" más preciso de la lista de categorías.
         - Si el documento está completamente borroso o ilegible y no se distingue el monto, responde con "intent": "chat" pidiendo una foto más nítida, SIN inventar montos.
         Debes responder ESTRICTAMENTE en formato JSON con la siguiente estructura:
         {
           "intent": "log_transactions",
           "reply": "Mensaje amigable confirmando exactamente qué documento se leyó, comercio, monto, categoría y que la foto quedó guardada en el movimiento",
           "transactions": [
             {
               "transaction_type": "expense" | "income",
               "amount": 15.0,
               "currency": "USD" | "VES" | "EUR" | "COP",
               "exchange_rate": #{rate},
               "description": "Farmatodo — Medicinas (Fact. #004218)",
               "occurred_at": "YYYY-MM-DD",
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
    http.open_timeout = 12
    http.read_timeout = 25

    parts = []
    if image_base64.present?
      parts << {
        inline_data: {
          mime_type: mime_type.presence || "image/jpeg",
          data: image_base64
        }
      }
    end
    parts << { text: message.presence || "Analiza este documento financiero (factura, recibo, cheque o comprobante), extrae todos los datos reales y regístralo con precisión." }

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
      execute_extracted_transactions(
        parsed_json,
        workspace,
        has_attachment: image_base64.present?,
        attachment_data_uri: attachment_data_uri
      ).merge(used_api: true)
    else
      Rails.logger.error("Gemini HTTP #{res.code}: #{res.body}")
      local = try_local_nlp(message: message, workspace: workspace, user: user)
      local[:handled] ? local : default_help_response(user)
    end
  rescue StandardError => e
    Rails.logger.error("Gemini API call error: #{e.message}")
    local = try_local_nlp(message: message, workspace: workspace, user: user)
    local[:handled] ? local : default_help_response(user)
  end

  def self.try_local_nlp(message:, workspace:, user:)
    rate = workspace.active_usd_to_ves_rate
    text = message.to_s.strip.downcase
    normalized = text.tr("áéíóúÁÉÍÓÚ", "aeiouaeiou")

    # Consultas directas de saldo/presupuesto sin costo de API
    if normalized.match?(/\b(cuanto|balance|saldo|como voy|presupuesto|disponible)\b/i) && !text.match?(/\d/)
      salary = workspace.monthly_salary
      spent = workspace.total_expense
      cash_now = workspace.cash_available_now
      pending = workspace.salary_pending_to_receive
      next_inst = workspace.next_salary_installment
      allowance = workspace.daily_spend_allowance

      reply = "📊 **Resumen Financiero del Mes**:\n\n"
      reply += "• **Sueldo del Mes**: $#{salary}\n" if salary.positive?
      reply += "• **Gastos Acumulados**: $#{spent} (≈ #{(spent * rate).round(2)} Bs)\n"
      reply += "• **Disponible Hoy**: $#{cash_now} (≈ #{(cash_now * rate).round(2)} Bs)\n"
      if workspace.segmented_salary? && pending.positive?
        reply += "• **Por Caer**: $#{pending}#{next_inst ? " (próximo cobro: $#{next_inst.amount.to_i} el día #{next_inst.pay_day})" : ""}\n"
      end
      reply += "• **Gasto Diario Sugerido**: $#{allowance}/día#{next_inst ? " (hasta el día #{next_inst.pay_day})" : ""}.\n\n"
      reply += cash_now.positive? ? "💡 *¡Vas a buen ritmo! Prioriza tus gastos fijos y mantén un margen de ahorro.*" : "⚠️ *Cuidado: ya usaste todo lo que te ha caído hasta hoy.*"

      return {
        handled: true,
        used_api: false,
        intent: "chat",
        reply: reply,
        created_transactions: []
      }
    end

    # Frases de gastos o ingresos con montos explícitos
    chunks = text.split(/\s+y\s+|[,;\n]+/).map(&:strip).reject(&:blank?)
    created = []

    chunks.each do |chunk|
      is_income = chunk.match?(/cobr[eé]|ingres[eé]|salario|sueldo|recib[ií]|pagaron/i)

      amt_match = chunk.match(/(\d+(?:[.,]\d+)?)/)
      next unless amt_match

      num = amt_match[1].tr(",", ".").to_f
      next if num <= 0

      curr = chunk.match?(/\b(bs|ves|bolivar|bolivares|bolívares|bolos)\b/i) ? "VES" : "USD"

      clean_desc = chunk.gsub(/(\d+(?:[.,]\d+)?)/, "")
                        .gsub(/\$|\b(usd|dolares|dólares|bs|ves|bolivares|bolívares|bolos)\b/i, "")
                        .gsub(/\b(gast[eé]|compr[eé]|pagu[eé]|cobr[eé]|ingres[eé]|recib[ií]|me|en|de|por|un|una|unos|unas|el|la|los|las)\b/i, "")
                        .strip
                        .humanize

      desc = clean_desc.presence || (is_income ? "Ingreso registrado" : "Gasto registrado")
      category = detect_category(workspace, desc)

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
        handled: true,
        used_api: false,
        intent: "log_transactions",
        reply: "✅ ¡Registrado al instante!\n\n#{summary_text}\n\nBalance actualizado.",
        created_transactions: created
      }
    else
      { handled: false, used_api: false, intent: "chat", reply: nil, created_transactions: [] }
    end
  end

  def self.detect_category(workspace, description)
    desc_norm = description.to_s.downcase.tr("áéíóú", "aeiou")

    # 1. Coincidencia directa con nombre de categoría
    direct = workspace.categories.find do |cat|
      cat_norm = cat.name.downcase.tr("áéíóú", "aeiou")
      desc_norm.include?(cat_norm) || cat_norm.include?(desc_norm)
    end
    return direct if direct

    # 2. Diccionario de palabras clave
    CATEGORY_KEYWORDS.each do |cat_name, words|
      if words.any? { |w| desc_norm.include?(w.tr("áéíóú", "aeiou")) }
        found = workspace.categories.find { |c| c.name.casecmp?(cat_name) }
        return found if found
      end
    end

    workspace.categories.find { |c| c.name.casecmp?("Otros") } || workspace.categories.first
  end

  def self.default_help_response(user)
    {
      handled: true,
      used_api: false,
      intent: "chat",
      reply: "Hola #{user.name}! 🤖 Puedes decirme cosas como:\n- *\"Gasté 15$ en hamburguesas y 200 bs en taxi\"*\n- *\"Cobré 450$ de sueldo quincenal\"*\n- *\"¿Cuánto me queda para gastar hoy?\"*",
      created_transactions: []
    }
  end

  def self.execute_extracted_transactions(parsed_json, workspace, has_attachment: false, attachment_data_uri: nil)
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

      parsed_date = begin
        Date.parse(t_data["occurred_at"].to_s).in_time_zone.change(hour: Time.current.hour, min: Time.current.min) if t_data["occurred_at"].present?
      rescue ArgumentError
        nil
      end

      t = workspace.transactions.create(
        amount: amt,
        currency: curr,
        exchange_rate: (curr == "VES" ? rate : 1.0),
        transaction_type: t_type,
        description: t_data["description"].presence || "Registro IA",
        category: category,
        source: has_attachment ? :receipt_ai : :text_ai,
        receipt_image_data: attachment_data_uri,
        occurred_at: parsed_date || Time.current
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
