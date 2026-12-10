# frozen_string_literal: true

require "google/apis/drive_v3"
require "google/apis/sheets_v4"
require "signet/oauth_2/client"

class GoogleSheetsSyncService
  SHEET_TAB_NAME = "Movimientos"
  HEADERS = [
    "Fecha",
    "Tipo",
    "Categoría",
    "Descripción",
    "Monto Original",
    "Moneda",
    "Tasa",
    "Monto Base",
    "Equivalente Bs",
    "Fuente"
  ].freeze

  def initialize(user)
    @user = user
  end

  # Clona la plantilla maestra (ENV['MASTER_GOOGLE_SHEET_ID']) o crea una hoja nueva
  # estructurada en el Google Drive del usuario.
  def provision_spreadsheet!(workspace)
    return workspace.google_sheet_id if workspace.google_sheet_id.present?

    credentials = build_credentials!
    master_id = ENV["MASTER_GOOGLE_SHEET_ID"].presence

    sheet_id = if master_id
                 copy_from_master_template(credentials, master_id, workspace)
               else
                 create_fresh_spreadsheet(credentials, workspace)
               end

    workspace.update!(google_sheet_id: sheet_id)
    sheet_id
  end

  # Agrega una transacción como fila en la pestaña "Movimientos"
  def append_transaction!(transaction)
    workspace = transaction.workspace
    return false unless workspace.auto_sync_sheets?

    credentials = build_credentials!
    sheet_id = workspace.google_sheet_id.presence || provision_spreadsheet!(workspace)
    return false if sheet_id.blank?

    sheets = sheets_client(credentials)
    rate = transaction.currency == "VES" ? transaction.exchange_rate.to_f : workspace.active_usd_to_ves_rate
    ves_equivalent = (transaction.amount_in_base_currency.to_f * rate).round(2)

    row = [
      transaction.occurred_at.strftime("%Y-%m-%d %H:%M"),
      transaction.expense? ? "Gasto" : "Ingreso",
      transaction.category&.name || "Otros",
      transaction.description.presence || "-",
      transaction.amount.to_f,
      transaction.currency,
      transaction.exchange_rate.to_f,
      transaction.amount_in_base_currency.to_f,
      ves_equivalent,
      transaction.source.humanize
    ]

    value_range = Google::Apis::SheetsV4::ValueRange.new(values: [row])
    sheets.append_spreadsheet_value(
      sheet_id,
      "#{SHEET_TAB_NAME}!A:J",
      value_range,
      value_input_option: "USER_ENTERED",
      insert_data_option: "INSERT_ROWS"
    )

    transaction.update_column(:synced_to_sheet, true)
    true
  end

  # Sincroniza en lote las transacciones pendientes del workspace
  def sync_pending_transactions!(workspace)
    pending = workspace.transactions.where(synced_to_sheet: false).order(:occurred_at)
    count = 0
    pending.find_each do |transaction|
      count += 1 if append_transaction!(transaction)
    end
    count
  end

  private

  def build_credentials!
    token = @user.refresh_google_token_if_needed! || @user.google_access_token
    raise "El usuario no tiene credenciales activas de Google. Inicia sesión con Google nuevamente." if token.blank?

    Signet::OAuth2::Client.new(access_token: token)
  end

  def drive_client(credentials)
    service = Google::Apis::DriveV3::DriveService.new
    service.authorization = credentials
    service
  end

  def sheets_client(credentials)
    service = Google::Apis::SheetsV4::SheetsService.new
    service.authorization = credentials
    service
  end

  def copy_from_master_template(credentials, master_id, workspace)
    drive = drive_client(credentials)
    file_metadata = Google::Apis::DriveV3::File.new(
      name: "FinanzasAI - #{workspace.name}"
    )
    copied = drive.copy_file(master_id, file_metadata)
    copied.id
  end

  def create_fresh_spreadsheet(credentials, workspace)
    sheets = sheets_client(credentials)
    spreadsheet = Google::Apis::SheetsV4::Spreadsheet.new(
      properties: Google::Apis::SheetsV4::SpreadsheetProperties.new(
        title: "FinanzasAI - #{workspace.name}"
      ),
      sheets: [
        Google::Apis::SheetsV4::Sheet.new(
          properties: Google::Apis::SheetsV4::SheetProperties.new(title: SHEET_TAB_NAME)
        )
      ]
    )

    created = sheets.create_spreadsheet(spreadsheet)

    # Escribir encabezados iniciales
    header_range = Google::Apis::SheetsV4::ValueRange.new(values: [HEADERS])
    sheets.update_spreadsheet_value(
      created.spreadsheet_id,
      "#{SHEET_TAB_NAME}!A1:J1",
      header_range,
      value_input_option: "USER_ENTERED"
    )

    created.spreadsheet_id
  end
end
