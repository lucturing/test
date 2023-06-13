# == Schema Information
#
# Table name: payday_instances
#
#  id                   :bigint           not null, primary key
#  disbursements        :jsonb            not null
#  matched_nsf_tran_ids :text             default([]), not null, is an Array
#  process_on           :date
#  processed_at         :datetime
#  results              :jsonb            not null
#  status               :string           default("pending"), not null
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  paycheck_id          :bigint           not null
#  paycheck_rule_id     :bigint           not null
#  tran_id              :integer
#
# Indexes
#
#  index_payday_instances_on_paycheck_id                      (paycheck_id)
#  index_payday_instances_on_paycheck_rule_id                 (paycheck_rule_id)
#  index_payday_instances_on_paycheck_rule_id_and_process_on  (paycheck_rule_id,process_on) UNIQUE
#  index_payday_instances_on_tran_id                          (tran_id)
#
# Foreign Keys
#
#  fk_rails_...  (paycheck_id => paychecks.id)
#  fk_rails_...  (paycheck_rule_id => paycheck_rules.id)
#
class PaydayInstance < ApplicationRecord
  PENDING = 'pending'
  CANCELED = 'canceled'
  EXPIRED = 'expired'
  SENT = 'sent'

  belongs_to :paycheck
  belongs_to :paycheck_rule
  belongs_to :tran, optional: true # a Tran that triggered processing
  has_many :transfers, as: :source
  has_many :trans, through: :transfers
  has_one :prediction_item, as: :source, dependent: :destroy
  has_many :possible_trans, through: :prediction_item

  before_validation :store_paycheck_ref
  after_save :run_predictions, if: :should_run_predictions?

  scope :unprocessed, -> { where(processed_at: nil) }
  scope :upcoming, -> { unprocessed.where('process_on >= ?', Date.today) }
  scope :not_canceled, -> { where.not(status: CANCELED) }

  enum status: {
         pending: PENDING,
         canceled: CANCELED,
         expired: EXPIRED,
         sent: SENT
       }

  delegate :frequency, to: :paycheck

  def store_paycheck_ref
    self.paycheck = paycheck_rule.paycheck unless paycheck
  end

  def process(async: true, tx: nil)
    update(tran: tx) if tx
    if async
      PaydayInstances::ProcessorJob.perform_later(id: id)
    else
      PaydayInstances::Processor.new(payday_instance: self).process
    end
  end

  def matching_trans_with_low_amount
    Tran.where(id: matched_nsf_tran_ids)
  end

  def amount_in_cents
    processable_disbursements.map { |d| d['amount_in_cents'] }.sum
  end

  def processable_disbursements
    disbursements.presence || paycheck_rule.disbursements
  end

  def processed_amount_in_cents
    results.map { |d| d['amount_in_cents'] }.sum if results.is_a?(Array)
  end

  def should_run_predictions?
    saved_change_to_disbursements? || saved_change_to_status? ||
      saved_change_to_processed_at? || saved_change_to_process_on?
  end

  # Used to display results in the payday_automation_succeeded summary email
  def enriched_results_for(user: nil)
    return [] unless results.is_a?(Array)

    results.map do |d|
      to = d['to_type'].constantize.find(d['to_id'])
      transfer = Transfer.find(d['transfer_id'])
      name =
        case to
        when Account
          to.team&.name
        when Counterparty
          to.name
        when Goal, BillReserve
          to.nickname
        end

      icon_url =
        if transfer.status.in?(Transfer::FAILED_STATUSES)
          'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-error-circle.png'
        elsif transfer.transaction_appeared_at?
          'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-green-circle.png'
        else
          # transfer is pending
          'https://d142whjg6dsdg2.cloudfront.net/emoji/checkmark-yellow-circle.png'
        end

      OpenStruct.new(
        amount_in_cents: d['amount_in_cents'],
        to: to,
        to_type: d['to_type'],
        transfer: transfer,
        name: name,
        icon_url: icon_url
      )
    end
  end

  def run_predictions
    Predictive::PaydayInstance.new(payday: self).process
  end

  # only display transactions that are book to subaccounts, or real.
  # dont show our internal book transaction debit or book credits across account
  def display_trans
    trans
      .where(account: paycheck.account)
      .where('trans.tp_id is not null or trans.subaccount_id is not null')
  end
end
