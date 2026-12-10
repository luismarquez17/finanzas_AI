# frozen_string_literal: true

class ProvisionUserSpreadsheetJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomic_backoff, attempts: 3

  def perform(workspace_id)
    workspace = Workspace.find_by(id: workspace_id)
    return unless workspace
    return if workspace.google_sheet_id.present?

    GoogleSheetsSyncService.new(workspace.user).provision_spreadsheet!(workspace)
  end
end
