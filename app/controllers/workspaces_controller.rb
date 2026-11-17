# frozen_string_literal: true

class WorkspacesController < ApplicationController
  def index
    @workspaces = current_user.workspaces.order(:name)
  end

  def new
    @workspace = current_user.workspaces.build(base_currency: "USD")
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

  private

  def workspace_params
    params.require(:workspace).permit(:name, :base_currency, :auto_sync_sheets)
  end
end
