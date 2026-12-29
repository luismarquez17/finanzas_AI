# frozen_string_literal: true

class AccountMailer < ApplicationMailer
  def reset_data_confirmation(user, token)
    @user = user
    @confirm_url = users_confirm_reset_data_url(token: token)

    mail(
      to: @user.email,
      subject: "Confirma el reinicio de tus datos en FinanzasAI"
    )
  end
end
