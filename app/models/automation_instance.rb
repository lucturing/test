# == Schema Information
#
# Table name: automation_instances
#
#  id                       :bigint           not null, primary key
#  deprecated_disbursements :jsonb
#  deprecated_results       :jsonb            not null
#  error_message            :string
#  fallback_amount_in_cents :integer
#  fallback_used            :boolean          default(FALSE), not null
#  manual_processor_type    :string
#  matched_nsf_tran_ids     :text             default([]), not null, is an Array
#  notifications_sent_at    :datetime
#  process_on               :date             not null
#  processed_at             :datetime
#  status                   :string           default("pending"), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  automation_id            :bigint           not null
#  automation_rule_id       :bigint           not null
#  manual_processor_id      :integer
#  tran_id                  :integer
#
# Indexes
#
#  index_automation_instances_on_automation_id                      (automation_id)
#  index_automation_instances_on_automation_rule_id                 (automation_rule_id)
#  index_automation_instances_on_automation_rule_id_and_process_on  (automation_rule_id,process_on) UNIQUE
#  index_automation_instances_on_notifications_sent_at              (notifications_sent_at)
#  index_automation_instances_on_tran_id                            (tran_id)
#
# Foreign Keys
#
#  fk_rails_...  (automation_id => automations.id)
#  fk_rails_...  (automation_rule_id => automation_rules.id)
#
class AutomationInstance < ApplicationRecord
  PENDING = 'pending'
  CANCELED = 'canceled'
  ERRORED = 'errored'
  EXPIRED = 'expired'
  SENT = 'sent'

  PROCESSED_STATUSES = [CANCELED, EXPIRED, SENT, ERRORED].freeze

  belongs_to :automation
  belongs_to :automation_rule
  belongs_to :tran, optional: true # a Tran that triggered processing
  belongs_to :manual_processor, optional: true, polymorphic: true
  has_many :transfers, as: :source
  has_many :trans, through: :transfers
  has_one :prediction_item, as: :source, dependent: :destroy
  has_one :account, through: :automation
  has_many :possible_trans, through: :prediction_item
  has_many :automation_disbursements, as: :source do
    def targeting(subaccount)
      find_by(target: subaccount)
    end
  end

  before_validation :store_automation_ref
  after_save :run_predictions, if: :should_run_predictions?

  scope :unprocessed, -> { where(processed_at: nil) }
  scope :processed, -> { sent.where.not(processed_at: nil) }
  scope :upcoming,
        -> { pending.unprocessed.where('process_on >= ?', Date.current) }
  scope :not_canceled, -> { where.not(status: CANCELED) }
  scope :not_expired, -> { where.not(status: EXPIRED) }
  scope :not_errored, -> { where.not(status: ERRORED) }
  scope :not_notified, -> { where(notifications_sent_at: nil) }

  validates :process_on, presence: true

  enum status: {
    pending: PENDING,
    canceled: CANCELED,
    expired: EXPIRED,
    errored: ERRORED,
    sent: SENT
  }

  delegate :frequency, to: :automation

  def store_automation_ref
    self.automation = automation_rule&.automation unless automation
  end

  def partially_processed?
    processed_at.present? &&
      automation_disbursements.exists?(
        fulfillment_status: AutomationDisbursement::PARTIALLY_FULFILLED
      )
  end

  def process(async: true, tx: nil)
    if tx
      update(tran: tx)
      tx.update(recurring_item_stream_id: automation.recurring_item_stream_id)
    end

    if async
      AutomationInstances::ProcessorJob.perform_later(id:)
    else
      AutomationInstances::Processor.new(automation_instance: self).process
    end
  end

  def mark_errored(error_message: nil)
    update(status: 'errored', error_message:)
  end

  def capture_disbursements
    # a automation instance may have the disbursements pre-captured and/or
    # edited by the user. In such cases, we do not want to overwrite
    return if automation_disbursements.present?

    # if disbursements have not been captured, capture it from the current
    # state of the rule.
    automation_rule.automation_disbursements.map do |ad|
      automation_disbursements.create(
        target: ad.target,
        amount_in_cents: ad.amount_in_cents,
        transfer_context: ad.transfer_context,
        zeta_payee_id: ad.zeta_payee_id,
        priority: ad.priority
      )
    end
  end

  def matching_trans_with_low_amount
    Tran.where(id: matched_nsf_tran_ids)
  end

  def amount_in_cents
    processable_disbursements.sum do |db|
      # Pass this in for when disbursements have not yet been captured
      db.expected_or_processed_amount_in_cents(for_instance: self)
    end
  end

  def processable_disbursements
    if automation_disbursements.present?
      automation_disbursements
    else
      automation_rule.automation_disbursements
    end
  end

  def processed_amount_in_cents
    results.map { |d| d['amount_in_cents'] }.sum if results.is_a?(Array)
  end

  def manually_processed?
    processed_at.present? && manual_processor.present?
  end

  def should_run_predictions?
    saved_change_to_status? || saved_change_to_processed_at? ||
      saved_change_to_process_on?
  end

  def results
    automation_disbursements.map do |d|
      OpenStruct.new(
        amount_in_cents: d.amount_in_cents,
        realized_amount_in_cents: d.realized_amount_in_cents,
        fulfillment_status: d.fulfillment_status,
        to_type: d.target_type,
        to_id: d.target_id,
        transfer_context: d.transfer_context,
        zeta_payee_id: d.zeta_payee_id,
        zeta_payee: d.zeta_payee,
        transfer_id: d.transfer_id,
        error_message: d.error_message,
        priority: d.priority
      )
    end || []
  end

  def trigger_amount_in_cents
    tran&.amount_in_cents
  end

  def disbursements
    set =
      if automation.lunchlady?
        AutomationInstances::DisbursementStrategies::Lunchlady.new(
          automation_instance: self,
          trigger_tx: OpenStruct.new(amount_in_cents: 1_000_000_00) # insanely high number just to get the raw amounts
        ).disbursement_amounts
      else
        []
      end
    automation_disbursements.map do |d|
      ll_matcher = set.select { |s| s[:disbursement].id == d.id }.first
      OpenStruct.new(
        amount_in_cents:
          if ll_matcher && !processed_at
            ll_matcher[:recommended_amount]
          else
            d.expected_or_processed_amount_in_cents
          end,
        to_type: d.target_type,
        to_id: d.target_id,
        transfer_context: d.transfer_context,
        zeta_payee_id: d.zeta_payee_id,
        zeta_payee: d.zeta_payee,
        priority: ll_matcher ? ll_matcher[:priority] : d.priority
      )
    end || []
  end

  # Only used to display results in the automation_automation_succeeded summary email
  def transaction_detection_range
    (
      process_on.to_date - AutomationInstances::ProcessingQualifier::BUFFER_DAYS
    )..(
      process_on.to_date + AutomationInstances::ProcessingQualifier::BUFFER_DAYS
    )
  end

  # Used to display results in the automation_automation_succeeded summary email
  def enriched_results_for(user: nil)
    return [] unless results.is_a?(Array)

    automation_disbursements
      .sort_by(&:priority)
      .map do |d|
        transfer = d.transfer_id ? Transfer.find_by(id: d.transfer_id) : nil
        name =
          case d.target
          when Account
            d.target.team&.name
          when Counterparty
            d.target.name
          when Goal, BillReserve
            d.target.nickname
          end

        icon_url =
          if d.fulfillment_status == AutomationDisbursement::ERROR ||
             !transfer || transfer.status.in?(Transfer::FAILED_STATUSES)
            'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-error-circle.png'
          elsif d.fulfillment_status ==
                AutomationDisbursement::PARTIALLY_FULFILLED
            'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-yellow-circle-2.png'
          elsif transfer.transaction_appeared_at?
            'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-green-circle.png'
          else
            # transfer is pending
            'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-yellow-circle.png'
          end

        OpenStruct.new(
          amount_in_cents: d.amount_in_cents,
          to: d.target,
          to_type: d.target_type,
          transfer:,
          name:,
          icon_url:,
          expected_or_processed_amount_in_cents:
            d.expected_or_processed_amount_in_cents
        )
      end
  end

  def run_predictions
    Predictive::AutomationInstance.new(automation_instance: self).process
  end

  # only display transactions that are book to subaccounts, or real.
  # dont show our internal book transaction debit or book credits across account
  def display_trans(for_accounts: [])
    trans
      .where(account: for_accounts.present? ? for_accounts : automation.account)
      .where('trans.tp_id is not null or trans.subaccount_id is not null')
  end
end
