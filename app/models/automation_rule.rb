# == Schema Information
#
# Table name: automation_rules
#
#  id                       :bigint           not null, primary key
#  automation_cycle         :string           not null
#  deleted_at               :datetime
#  deleter_type             :string
#  deprecated_disbursements :jsonb
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  automation_id            :bigint           not null
#  deleter_id               :integer
#
# Indexes
#
#  index_automation_rules_on_automation_id  (automation_id)
#
# Foreign Keys
#
#  fk_rails_...  (automation_id => automations.id)
#
class AutomationRule < ApplicationRecord
  DEFAULT_AUTOMATION_CYCLE = 'a'
  attr_accessor :skip_automation_instance_creation

  belongs_to :automation
  belongs_to :deleter, polymorphic: true, optional: true
  has_many :automation_instances
  has_many :automation_disbursements, as: :source do
    def targeting(subaccount)
      find_by(target: subaccount)
    end
  end

  scope :not_deleted,
        lambda {
          joins(:automation)
            .where(deleted_at: nil)
            .merge(Automation.not_deleted)
        }
  scope :active,
        lambda {
          joins(:automation).where(deleted_at: nil).merge(Automation.active)
        }

  after_create :create_automation_instances
  after_save :run_predictions, if: :should_run_predictions?

  delegate :active?, to: :automation

  def deleted?
    deleted_at.present?
  end

  # this exists just to proxy to automation until we take on specific
  # schedule management of a/b cycles
  def next_schedule_date
    automation.next_predicted_date
  end

  def next_instance
    @next_instance ||=
      automation_instances
      .unprocessed
      .where(
        'process_on >= ?',
        Date.today -
          AutomationInstances::ProcessingQualifier::BUFFER_DAYS.days
      )
      .first
  end

  def schedule
    automation.schedule_calc.list
  end

  def create_automation_instances
    return unless automation.active? && !skip_automation_instance_creation

    AutomationInstances::Upserter.new(automation_rule: self).process
  end

  def should_run_predictions?
    saved_change_to_automation_cycle? || saved_change_to_deleted_at?
  end

  def run_predictions
    automation_instances.pending.unprocessed.each { |pi| pi.run_predictions }
  end

  def amount_in_cents
    disbursements.map { |d| d['amount_in_cents'] }.sum
  end

  # Allow AutomationInstance to be passed in to accurately
  # calculate disbursements for a specific instance
  def disbursements(for_instance: nil)
    # set =
    #   if next_instance
    #     AutomationInstances::DisbursementStrategies::Lunchlady.new(
    #       automation_instance: next_instance,
    #       trigger_tx: OpenStruct.new(amount_in_cents: 1_000_000_00) # insanely high number just to get the raw amounts
    #     ).disbursement_amounts
    #   else
    #     []
    #   end

    # automation_disbursements.map do |ad|
    #   ll_matcher = set.select { |s| s[:disbursement].id == ad.id }.first
    #   OpenStruct.new(
    #     amount_in_cents:
    #       ad.expected_or_processed_amount_in_cents(for_instance:),
    #     lunchlady_amount_in_cents:
    #       if ll_matcher
    #         ll_matcher[:recommended_amount]
    #       else
    #         ad.lunchlady_estimated_amount_in_cents(
    #           for_instance: for_instance || next_instance
    #         )
    #       end,
    #     priority: ll_matcher ? ll_matcher[:priority] : ad.priority,
    #     to_type: ad.target_type,
    #     to_id: ad.target_id,
    #     transfer_context: ad.transfer_context || Transfer::DEFAULT_CONTEXT,
    #     zeta_payee_id: ad.zeta_payee_id,
    #     zeta_payee: ad.zeta_payee
    #   )
    # end || []
    automation_disbursements.map do |ad|
      ad.instance_for_amount_calculation = for_instance
      ad
    end
  end
end
