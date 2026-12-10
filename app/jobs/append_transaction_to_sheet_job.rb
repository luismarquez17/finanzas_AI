# frozen_string_literal: true

class AppendTransactionToSheetJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomic_backoff, attempts: 3

  def perform(transaction_id)
    transaction = Transaction.find_by(id: transaction_id)
    return unless transaction
    return if transaction.synced_to_sheet?

    workspace = transaction.workspace
    return unless workspace.auto_sync_sheets?

    GoogleSheetsSyncService.new(workspace.user).append_transaction!(transaction)
  end
end
