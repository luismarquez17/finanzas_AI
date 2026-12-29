class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_FROM", "FinanzasAI <no-reply@finanzasai.app>")
  layout "mailer"
end
