# frozen_string_literal: true

class WorkspacesController < ApplicationController
  def index
    @workspaces = current_user.workspaces.order(:name)
  end

  def new
    @workspace = current_user.workspaces.build(base_currency: "USD", monthly_salary: 0.0)
  end

  def create
    @workspace = current_user.workspaces.build(workspace_params)

    if @workspace.save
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

  private

  def workspace_params
    params.require(:workspace).permit(:name, :base_currency, :monthly_salary, :auto_sync_sheets)
  end
end
