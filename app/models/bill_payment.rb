# == Schema Information
#
# Table name: bill_payments
#
#  id                              :bigint           not null, primary key
#  amount_in_cents                 :integer          not null
#  bill_idempotency_key            :string
#  canceled_at                     :datetime
#  canceler_type                   :string
#  context                         :string           default("billpay"), not null
#  counterparty_notified_at        :datetime
#  deprecated_deliver_by_date      :date
#  deprecated_from_type            :string
#  deprecated_original_send_date   :date
#  deprecated_send_date            :date
#  deprecated_tp_error             :string
#  deprecated_tp_status            :string
#  deprecated_will_deliver         :boolean          default(TRUE)
#  due_date                        :date             not null
#  error_message                   :string
#  memo                            :string
#  payable                         :boolean          default(FALSE)
#  processed_at                    :datetime
#  remediation_expired_at          :datetime
#  source_synced_at                :datetime
#  status                          :string           default("pending")
#  transaction_appeared_at         :date
#  user_edited_amount              :boolean          default(FALSE)
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  account_id                      :integer          not null
#  bill_id                         :integer
#  canceler_id                     :integer
#  deprecated_bill_counterparty_id :integer
#  deprecated_creator_id           :integer
#  deprecated_from_id              :integer
#  deprecated_tp_id                :string
#
# Indexes
#
#  index_bill_payments_on_account_id                (account_id)
#  index_bill_payments_on_bill_id                   (bill_id)
#  index_bill_payments_on_bill_idempotency_key      (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at               (canceled_at)
#  index_bill_payments_on_context                   (context)
#  index_bill_payments_on_counterparty_notified_at  (counterparty_notified_at)
#  index_bill_payments_on_transaction_appeared_at   (transaction_appeared_at)
#

class BillPayment < ApplicationRecord
  PENDING_STATUS = 'pending'
  PROCESSED_STATUS = 'processed'
  COMPLETED_STATUS = 'completed'
  ERROR_STATUS = 'error'
  CANCELED_STATUS = 'canceled'

  belongs_to :account
  belongs_to :bill, optional: true
  belongs_to :bill_counterparty, optional: true
  belongs_to :canceler, polymorphic: true, optional: true

  has_many :trans
  has_many :prediction_items, as: :source, dependent: :destroy
  has_one :transfer, as: :source

  validates_presence_of :amount_in_cents, :account_id

  before_create :set_bill_idempotency_key

  scope :not_canceled, -> { where(canceled_at: nil) }
  scope :unpaid, -> { where(transaction_appeared_at: nil) }
  scope :paid, -> { where.not(transaction_appeared_at: nil) }
  scope :eligible_for_transaction_association,
        -> { not_canceled.unpaid.where(context: 'billpay') }
  scope :payable, -> { where(payable: true) }
  scope :incomplete, -> { where(status: [PENDING_STATUS, PROCESSED_STATUS]) }

  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?
  after_commit :instrument_save

  enum status: {
         pending: PENDING_STATUS, # just created; default
         processed: PROCESSED_STATUS, # post-creation processing completed
         completed: COMPLETED_STATUS, # TX associated (payable) or due date passed (tracked)
         canceled: CANCELED_STATUS, # user canceled/skipped, or was cancelled for reissue
         error: ERROR_STATUS # autopay transfer errored
       }

  class << self
    def cull_extended_unpaid
      all
        .incomplete
        .where('due_date <= ?', 4.months.ago)
        .update_all(status: CANCELED_STATUS)
    end

    def enqueue_eligible_for_processing
      all
        .where(due_date: Date.current)
        .pluck(:id)
        .map { |id| BillPayments::ProcessorJob.perform_later(id: id) }
    end

    def enqueue_eligible_for_expiry
      all
        .where(
          status: CANCELED_STATUS,
          canceler_id: nil,
          remediation_expired_at: nil
        )
        .pluck(:id)
        .map { |id| BillPayments::RemediationExpiryJob.perform_later(id: id) }
    end
  end

  def canceled_by_user?
    canceler_id.present?
  end

  def should_update_prediction_data?
    saved_change_to_amount_in_cents? || saved_change_to_canceled_at? ||
      saved_change_to_transaction_appeared_at?
  end

  def editable?
    true
  end

  def set_bill_idempotency_key
    self.bill_idempotency_key =
      if bill_id
        Digest::MD5.hexdigest("bill-#{bill_id}-date-#{due_date}")
      else
        SecureRandom.hex
      end
  end

  def mark_canceled(canceler: nil)
    return true if canceled?

    # only if xfer could be cancelled
    if transfer.present?
      if transfer.status != Transfer::CANCELED_STATUS
        transfer.cancel!(
          by_user: canceler.present?,
          error_message: 'This bill payment has been canceled'
        )
        return false if transfer.reload.status != Transfer::CANCELED_STATUS
      end
    end

    update(
      canceled_at: Time.current,
      canceler: canceler,
      status: CANCELED_STATUS,
      bill_idempotency_key:
        bill_id ? "#{bill_idempotency_key}-canceled-#{Time.now.to_i}" : nil
    )

    bill.create_upcoming_payments if bill && bill&.active?
    true
  end

  def mark_errored(reason:)
    return true if error?

    update(
      error_message: reason,
      status: ERROR_STATUS,
      bill_idempotency_key:
        bill_id ? "#{bill_idempotency_key}-errored-#{Time.now.to_i}" : nil
    )
  end

  def canceled?
    canceled_at.present?
  end

  def update_amount_and_reissue(amount_in_cents:, user_edited: false)
    return false unless amount_in_cents.to_i > 0

    update(amount_in_cents: amount_in_cents, user_edited_amount: user_edited)
  end

  def run_predictions
    PredictionItem.create(
      source: self,
      amount_in_cents: amount_in_cents,
      amount_type: 'debit',
      code: 'BillPayment',
      status: 'active',
      confidence_score: 100,
      account: account
    )
  end

  def update_prediction_data
    return true unless prediction_items.present?
    prediction_items.update(amount_in_cents: amount_in_cents)
    prediction_items.map do |pi|
      to_update =
        if transaction_appeared_at || canceled_at
          { expired_at: canceled_at || Time.now.utc }
        else
          { amount_in_cents: -amount_in_cents, display_date: due_date }
        end
      if to_update.keys.present?
        pi.possible_trans.not_expired.update_all(to_update)
      end
    end
  end

  def instrument_save
    account.users.each do |user|
      Notifications::Event.instrument(
        Notifications::Event::BILL_PAYMENT_SAVED,
        id: id,
        account_id: account_id,
        user_id: user.id,
        affects_bill_reserve?:
          saved_change_to_amount_in_cents? || saved_change_to_canceled_at? ||
            saved_change_to_transaction_appeared_at? || saved_change_to_status?
      )
    end
  end
end
