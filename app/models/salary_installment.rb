# frozen_string_literal: true

class SalaryInstallment < ApplicationRecord
  belongs_to :workspace

  validates :label, presence: true
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :pay_day, presence: true, inclusion: { in: 1..31 }

  after_commit :sync_workspace_monthly_salary

  scope :ordered_by_day, -> { order(:pay_day, :id) }

  def received_in_month?(month = Date.current)
    today = Date.current
    if month.year < today.year || (month.year == today.year && month.month < today.month)
      true
    elsif month.year > today.year || (month.year == today.year && month.month > today.month)
      false
    else
      pay_day <= today.day
    end
  end

  private

  def sync_workspace_monthly_salary
    return unless workspace && !workspace.destroyed?

    total = workspace.salary_installments.sum(:amount)
    workspace.update_column(:monthly_salary, total) if workspace.salary_installments.exists?
  end
end
