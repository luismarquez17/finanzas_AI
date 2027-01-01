# frozen_string_literal: true

require "csv"

class ReportsController < ApplicationController
  def index
    @workspace = current_workspace
    @month = parse_month(params[:month])
    @prev_month = (@month - 1.month).strftime("%Y-%m")
    @next_month = (@month + 1.month).strftime("%Y-%m")
    @transactions = @workspace.current_month_transactions(@month).chronological.includes(:category)
    @categories = @workspace.categories.order(:name)
    @rate = @workspace.active_usd_to_ves_rate

    @total_income = @workspace.total_income(@month)
    @total_expense = @workspace.total_expense(@month)
    @net_balance = @workspace.net_balance(@month)
    @salary = @workspace.monthly_salary
    @pending_sync_count = @workspace.transactions.where(synced_to_sheet: false).count

    respond_to do |format|
      format.html
      format.csv do
        filename = "finanzas_ai_#{@workspace.name.parameterize}_#{@month.strftime('%Y_%m')}.csv"
        send_data generate_csv(@transactions, @rate),
                  filename: filename,
                  type: "text/csv; charset=utf-8",
                  disposition: "attachment"
      end
    end
  end

  private

  def parse_month(raw)
    return Date.current if raw.blank?

    raw.length == 7 ? Date.strptime(raw, "%Y-%m") : Date.parse(raw)
  rescue ArgumentError
    Date.current
  end

  def generate_csv(transactions, rate)
    # UTF-8 BOM para que Excel abra acentos y caracteres especiales correctamente
    bom = "\uFEFF"
    csv_data = CSV.generate(headers: true) do |csv|
      csv << [
        "Fecha",
        "Tipo",
        "Categoría",
        "Descripción",
        "Monto Original",
        "Moneda",
        "Tasa",
        "Monto Base (#{@workspace.base_currency})",
        "Equivalente Bs",
        "Fuente"
      ]

      transactions.each do |t|
        ves_eq = (t.amount_in_base_currency.to_f * rate).round(2)
        csv << [
          t.occurred_at.strftime("%Y-%m-%d %H:%M"),
          t.expense? ? "Gasto" : "Ingreso",
          t.category&.name || "Otros",
          t.description.presence || "-",
          t.amount.to_f,
          t.currency,
          t.exchange_rate.to_f,
          t.amount_in_base_currency.to_f,
          ves_eq,
          t.source.humanize
        ]
      end
    end

    bom + csv_data
  end
end
