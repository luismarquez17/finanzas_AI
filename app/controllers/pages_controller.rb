# frozen_string_literal: true

class PagesController < ApplicationController
  skip_before_action :authenticate_user!

  def landing
    redirect_to root_path if user_signed_in?
  end

  def privacy; end

  def terms; end
end
