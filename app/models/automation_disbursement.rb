# == Schema Information
#
# Table name: automation_disbursements
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer
#  error_message            :string
#  fulfillment_status       :string           default("pending")
#  priority                 :integer          default(0)
#  realized_amount_in_cents :integer
#  source_type              :string
#  target_type              :string
#  transfer_context         :string           default("transfer"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  source_id                :integer
#  target_id                :integer
#  transfer_id              :integer
#  zeta_payee_id            :integer
#
# Indexes
#
#  index_automation_disbursements_on_priority                   (priority)
#  index_automation_disbursements_on_source_type_and_source_id  (source_type,source_id)
#  index_automation_disbursements_on_target_type_and_target_id  (target_type,target_id)
#  index_automation_disbursements_on_transfer_id                (transfer_id)
#  unique_automation_disbursements                              (source_type,source_id,target_type,target_id) UNIQUE
#
class AutomationDisbursement < ApplicationRecord
  PARTIALLY_FULFILLED = 'partially_fulfilled'.freeze
  FULFILLED = 'fulfilled'.freeze
  ERROR = 'error'.freeze
  PENDING = 'pending'.freeze

  BILL = 'bill'.freeze
  GOAL = 'goal'.freeze
  OTHER_ACCOUNT = 'other_account'.freeze
  attr_accessor :instance_for_amount_calculation

  belongs_to :source, polymorphic: true
  belongs_to :target, polymorphic: true
  belongs_to :zeta_payee, optional: true, class_name: 'User'
  belongs_to :transfer, optional: true

  validates_presence_of :source_id,
                        :source_type,
                        :target_id,
                        :target_type,
                        :amount_in_cents
  validates :amount_in_cents, numericality: { greater_than: 0 }

  after_save :update_predictions
  after_destroy :update_predictions

  def to_creation_params
    {
      target_type:,
      target_id:,
      amount_in_cents:,
      zeta_payee_id:,
      transfer_context:,
      priority:
    }
  end

  def expected_or_processed_amount_in_cents(for_instance: nil)
    calc_for_instance =
      if for_instance.present? && for_instance.is_a?(AutomationInstance)
        for_instance
      elsif instance_for_amount_calculation.present?
        instance_for_amount_calculation
      elsif source.is_a?(AutomationInstance)
        source
      end

    if calc_for_instance.present?
      if calc_for_instance.processed_at?
        realized_amount_in_cents || amount_in_cents
      else
        lunchlady_estimated_amount_in_cents(for_instance: calc_for_instance) ||
          amount_in_cents
      end
    else
      amount_in_cents
    end
  end

  def lunchlady_estimated_amount_in_cents(for_instance: nil)
    calc_for_instance =
      if for_instance.present? && for_instance.is_a?(AutomationInstance)
        for_instance
      elsif instance_for_amount_calculation.present?
        instance_for_amount_calculation
      elsif source.is_a?(AutomationInstance)
        source
      end

    @lunchlady_estimated_amount_in_cents ||=
      if calc_for_instance.blank? || source.automation.user_defined?
        return amount_in_cents # Only calc for automation instances
      elsif source.automation.lunchlady?
        case disbursement_category
        when AutomationDisbursement::BILL
          recommendation =
            AutomationInstances::DisbursementCalculators::BillRecommendation
            .new(
              bill: target.bill,
              automation_instance: calc_for_instance,
              available_amount: source.automation.amount_in_cents
            )
          recommendation.amount_in_cents
        when AutomationDisbursement::GOAL, AutomationDisbursement::OTHER_ACCOUNT
          allotted = amount_in_cents.clamp(0, source.automation.amount_in_cents)
          allotted
        end
      end
  end

  def sort_by_params(user: nil)
    [category_order, priority, name(user:)]
  end

  def name(user: nil)
    case target
    when Account
      if transfer_context == PaySomeone::Query::ZETA_PAY_CONTEXT &&
         target.zeta_pay_eligible? && zeta_payee&.zeta_tags&.active.present?
        "$#{zeta_payee.zeta_tags.active.name}"
      elsif target.users.include?(user)
        "#{target.owner_first_names.possessive} Zeta account"
      else
        "an external account (***#{target.mask})"
      end
    when Counterparty
      target.name
    when Subaccount, BillReserve, Goal
      target.nickname
    end
  end

  def disbursement_category
    case target_type
    when 'BillReserve'
      BILL
    when 'Goal'
      GOAL
    when 'Account', 'Counterparty'
      OTHER_ACCOUNT
    end
  end

  def category_order
    case disbursement_category
    when BILL
      1
    when GOAL
      2
    when OTHER_ACCOUNT
      3
    else
      4
    end
  end

  def update_predictions
    source.reload.run_predictions if source.respond_to?(:run_predictions)
  end
end
