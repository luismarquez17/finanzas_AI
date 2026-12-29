# frozen_string_literal: true

module Admin
  class PaymentSettingsController < BaseController
    def update
      @setting = PaymentSetting.current
      if @setting.update(setting_params)
        redirect_to admin_root_path, notice: "✅ Datos de Pago Móvil, Binance y WhatsApp actualizados."
      else
        redirect_to admin_root_path, alert: "Error al guardar configuración: #{@setting.errors.full_messages.join(', ')}"
      end
    end

    private

    def setting_params
      params.require(:payment_setting).permit(
        :pagomovil_bank,
        :pagomovil_id,
        :pagomovil_phone,
        :binance_pay_id,
        :binance_email,
        :whatsapp_number,
        :lifetime_price_usd,
        :pro_price_usd,
        :extra_workspace_price_usd
      )
    end
  end
end
