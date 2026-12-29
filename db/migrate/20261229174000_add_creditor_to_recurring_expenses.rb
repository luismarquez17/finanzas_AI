# frozen_string_literal: true

class AddCreditorToRecurringExpenses < ActiveRecord::Migration[7.1]
  def change
    add_column :recurring_expenses, :creditor, :string
  end
end
