# frozen_string_literal: true

module ApplicationHelper
  def format_dual_currency(amount, currency = "USD", workspace = nil)
    workspace ||= current_workspace
    return "" unless amount

    amt = amount.to_f
    curr = currency.to_s.upcase
    rate = workspace ? workspace.active_usd_to_ves_rate : 53.0

    if curr == "USD"
      ves_amount = amt * rate
      content_tag(:span, class: "inline-flex items-baseline gap-1.5 flex-wrap") do
        concat content_tag(:strong, number_to_currency(amt, unit: "$", precision: 2), class: "font-mono font-bold")
        concat content_tag(:span, "(≈ #{number_to_currency(ves_amount, unit: 'Bs ', delimiter: '.', separator: ',', precision: 2)})", class: "text-[11px] font-mono text-slate-400 font-normal opacity-90")
      end
    elsif curr == "VES"
      usd_amount = rate.positive? ? (amt / rate) : 0.0
      content_tag(:span, class: "inline-flex items-baseline gap-1.5 flex-wrap") do
        concat content_tag(:strong, "#{number_to_currency(amt, unit: 'Bs ', delimiter: '.', separator: ',', precision: 2)}", class: "font-mono font-bold")
        concat content_tag(:span, "(≈ #{number_to_currency(usd_amount, unit: '$', precision: 2)})", class: "text-[11px] font-mono text-slate-400 font-normal opacity-90")
      end
    else
      content_tag(:span, number_to_currency(amt, unit: "#{curr} ", precision: 2), class: "font-mono font-bold")
    end
  end
end
