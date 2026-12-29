# frozen_string_literal: true

module Admin
  class PaymentReportsController < BaseController
    before_action :set_report

    def approve
      @report.approve!

      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace(@report, partial: "admin/payment_reports/payment_report", locals: { report: @report }),
            turbo_stream.replace("admin_pending_badge", partial: "admin/payment_reports/pending_badge", locals: { count: PaymentReport.pending.count })
          ]
        end
        format.html do
          notice_msg = if @report.extra_workspace?
                         "✅ Pago aprobado y +1 Espacio Adicional activado para #{@report.user.email}."
                       else
                         "✅ Pago aprobado y plan #{@report.plan_tier.upcase} activado para #{@report.user.email}."
                       end
          redirect_to admin_root_path, notice: notice_msg
        end
      end
    end

    def reject
      @report.reject!

      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: [
            turbo_stream.replace(@report, partial: "admin/payment_reports/payment_report", locals: { report: @report }),
            turbo_stream.replace("admin_pending_badge", partial: "admin/payment_reports/pending_badge", locals: { count: PaymentReport.pending.count })
          ]
        end
        format.html { redirect_to admin_root_path, notice: "Comprobante rechazado." }
      end
    end

    private

    def set_report
      @report = PaymentReport.find(params[:id])
    end
  end
end
