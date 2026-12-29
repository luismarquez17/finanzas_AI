# frozen_string_literal: true

class WorkspacesController < ApplicationController
  def index
    @workspaces = current_user.workspaces.order(:name)
  end

  def new
    unless current_user.can_create_workspace?
      extra_price = PaymentSetting.current.extra_workspace_price_usd.to_i
      redirect_to pricing_path(plan: "extra_workspace", anchor: "reportar-pago"),
                  alert: "Tu cuenta incluye #{current_user.max_workspaces_count} espacio(s). Adquiere un Espacio Adicional ($#{extra_price} USD) para crear otro espacio (Negocio, Pareja, Hogar)." and return
    end

    @workspace = current_user.workspaces.build(base_currency: "USD", monthly_salary: 0.0)
  end

  def create
    unless current_user.can_create_workspace?
      extra_price = PaymentSetting.current.extra_workspace_price_usd.to_i
      redirect_to pricing_path(plan: "extra_workspace", anchor: "reportar-pago"),
                  alert: "Tu cuenta incluye #{current_user.max_workspaces_count} espacio(s). Adquiere un Espacio Adicional ($#{extra_price} USD) para crear otro espacio (Negocio, Pareja, Hogar)." and return
    end

    @workspace = current_user.workspaces.build(workspace_params)

    if @workspace.save
      User::DEFAULT_CATEGORIES.each { |cat| @workspace.categories.create!(cat) }
      session[:workspace_id] = @workspace.id
      redirect_to root_path, notice: "Espacio '#{@workspace.name}' creado exitosamente."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def switch
    workspace = current_user.workspaces.find(params[:id])
    session[:workspace_id] = workspace.id
    redirect_back(fallback_location: root_path, notice: "Espacio cambiado a '#{workspace.name}'")
  end

  def update_salary
    workspace = current_workspace
    salary = params[:monthly_salary].to_f
    if workspace.update(monthly_salary: salary)
      redirect_back(fallback_location: root_path, notice: "Sueldo mensual base actualizado a $#{salary}.")
    else
      redirect_back(fallback_location: root_path, alert: "Error al actualizar sueldo.")
    end
  end

  def refresh_rate
    workspace = current_workspace
    new_rate = ExchangeRateService.fetch_live_ves_rate
    if new_rate
      rate_record = workspace.exchange_rates.find_or_initialize_by(from_currency: "USD", to_currency: "VES")
      rate_record.update(rate: new_rate, rate_label: "Oficial BCV")
      workspace.update_column(:currency_rate_updated_at, Time.current)
      redirect_back(fallback_location: root_path, notice: "Tasa del día actualizada a #{new_rate} Bs/USD.")
    else
      redirect_back(fallback_location: root_path, notice: "Tasa mantenida en #{workspace.active_usd_to_ves_rate} Bs/USD.")
    end
  end

  def connect_sheet
    workspace = current_workspace

    unless current_user.can_sync_sheets?
      redirect_to pricing_path, alert: "La sincronización automática con Google Sheets es una función Pro / Lifetime." and return
    end

    unless current_user.has_google_credentials?
      redirect_to reports_path, alert: "Primero debes iniciar sesión con Google para autorizar el acceso a tu Google Drive." and return
    end

    service = GoogleSheetsSyncService.new(current_user)
    service.provision_spreadsheet!(workspace)
    synced = service.sync_pending_transactions!(workspace)

    redirect_to reports_path, notice: "¡Google Sheet conectado! Se sincronizaron #{synced} movimientos."
  rescue StandardError => e
    Rails.logger.error("Google Sheets connect error: #{e.message}")
    redirect_to reports_path, alert: "No se pudo conectar con Google Sheets: #{e.message}"
  end

  def sync_sheets
    workspace = current_workspace

    unless current_user.can_sync_sheets?
      redirect_to pricing_path, alert: "Actualiza tu plan para sincronizar con Google Sheets." and return
    end

    unless current_user.has_google_credentials?
      redirect_to reports_path, alert: "Inicia sesión con Google para sincronizar tus movimientos." and return
    end

    synced = GoogleSheetsSyncService.new(current_user).sync_pending_transactions!(workspace)
    redirect_to reports_path, notice: "Sincronización completada: #{synced} movimientos enviados a Google Sheets."
  rescue StandardError => e
    Rails.logger.error("Google Sheets sync error: #{e.message}")
    redirect_to reports_path, alert: "Error al sincronizar con Google Sheets: #{e.message}"
  end

  private

  def workspace_params
    params.require(:workspace).permit(:name, :base_currency, :monthly_salary, :auto_sync_sheets)
  end
end
