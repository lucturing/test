# == Schema Information
#
# Table name: paycheck_rules
#
#  id                       :bigint           not null, primary key
#  deleted_at               :datetime
#  deleter_type             :string
#  deprecated_disbursements :jsonb
#  paycheck_cycle           :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  deleter_id               :integer
#  paycheck_id              :bigint           not null
#
# Indexes
#
#  index_paycheck_rules_on_paycheck_id  (paycheck_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#
class PaycheckRule < ApplicationRecord
  DEFAULT_PAYCHECK_CYCLE = 'a'

  belongs_to :paycheck
  belongs_to :deleter, polymorphic: true, optional: true
  has_many :payday_instances
  has_many :automation_disbursements, as: :source

  scope :not_deleted,
        -> {
          joins(:paycheck).where(deleted_at: nil).merge(Paycheck.not_deleted)
        }
  scope :active,
        -> { joins(:paycheck).where(deleted_at: nil).merge(Paycheck.active) }

  after_create :create_payday_instances
  after_save :run_predictions, if: :should_run_predictions?

  delegate :active?, to: :paycheck

  def deleted?
    deleted_at.present?
  end

  # this exists just to proxy to paycheck until we take on specific
  # schedule management of a/b cycles
  def next_schedule_date
    paycheck.schedule_calc.next_date
  end

  def schedule
    paycheck.schedule_calc.list
  end

  def create_payday_instances
    if paycheck.active?
      PaydayInstances::Upserter.new(paycheck_rule: self).process
    end
  end

  def should_run_predictions?
    saved_change_to_paycheck_cycle? || saved_change_to_deleted_at?
  end

  def run_predictions
    payday_instances.pending.unprocessed.each { |pi| pi.run_predictions }
  end

  def amount_in_cents
    disbursements.map { |d| d['amount_in_cents'] }.sum
  end

  def disbursements
    automation_disbursements.map do |d|
      OpenStruct.new(
        amount_in_cents: d.amount_in_cents,
        to_type: d.target_type,
        to_id: d.target_id
      )
    end || []
  end
end
