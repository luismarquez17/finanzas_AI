# frozen_string_literal: true

class CategoriesController < ApplicationController
  before_action :set_workspace
  before_action :set_category, only: %i[edit update destroy]

  def index
    @categories = @workspace.categories.order(:name)
    @month = Date.current
  end

  def new
    @category = @workspace.categories.build(color: "#10B981")
  end

  def create
    @category = @workspace.categories.build(category_params)
    if @category.save
      redirect_to categories_path, notice: "Categoría '#{@category.name}' creada."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit; end

  def update
    if @category.update(category_params)
      redirect_to categories_path, notice: "Categoría actualizada."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @category.destroy
    redirect_to categories_path, notice: "Categoría eliminada."
  end

  private

  def set_workspace
    @workspace = current_workspace
  end

  def set_category
    @category = @workspace.categories.find(params[:id])
  end

  def category_params
    params.require(:category).permit(:name, :icon, :color, :monthly_budget)
  end
end
