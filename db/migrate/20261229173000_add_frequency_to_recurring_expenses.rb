# frozen_string_literal: true

class AddFrequencyToRecurringExpenses < ActiveRecord::Migration[7.1]
  def change
    add_column :recurring_expenses, :frequency, :integer, default: 0, null: false
    add_column :recurring_expenses, :day_of_week, :integer, default: 1, null: false
  end
end
