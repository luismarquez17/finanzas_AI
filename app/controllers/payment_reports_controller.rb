# frozen_string_literal: true

class PaymentReportsController < ApplicationController
  def create
    @report = current_user.payment_reports.build(report_params)
    @report.plan_tier = :pro unless @report.pro? || @report.extra_workspace?

    if params.dig(:payment_report, :receipt_file).present?
      file = params[:payment_report][:receipt_file]
      if file.size <= 2.megabytes
        encoded = Base64.strict_encode64(file.read)
        @report.receipt_image_data = "data:#{file.content_type};base64,#{encoded}"
      else
        redirect_to pricing_path, alert: "La captura de pago debe pesar menos de 2MB." and return
      end
    end

    if @report.save
      redirect_to pricing_path, notice: "✅ ¡Comprobante ##{@report.reference_number} enviado! Te activaremos el plan en cuanto confirmemos el pago."
    else
      redirect_to pricing_path, alert: "Revisa los datos del comprobante: #{@report.errors.full_messages.join(', ')}"
    end
  end

  private

  def report_params
    params.require(:payment_report).permit(:plan_tier, :payment_method, :reference_number, :amount_paid, :currency, :notes)
  end
end
