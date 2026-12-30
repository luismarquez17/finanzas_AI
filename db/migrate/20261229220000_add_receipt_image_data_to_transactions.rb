# frozen_string_literal: true

class AddReceiptImageDataToTransactions < ActiveRecord::Migration[7.1]
  def change
    add_column :transactions, :receipt_image_data, :text
  end
end
