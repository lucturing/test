# == Schema Information
#
# Table name: bill_payments
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  bill_idempotency_key     :string
#  canceled_at              :datetime
#  canceler_type            :string
#  context                  :string           default("billpay"), not null
#  counterparty_notified_at :datetime
#  deliver_by_date          :date
#  due_date                 :date             not null
#  from_type                :string           not null
#  memo                     :string
#  original_send_date       :date
#  processed_at             :datetime
#  remediation_expired_at   :datetime
#  send_date                :date             not null
#  source_synced_at         :datetime
#  tp_error                 :string
#  tp_status                :string
#  transaction_appeared_at  :date
#  user_edited_amount       :boolean          default(FALSE)
#  will_deliver             :boolean          default(TRUE), not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  bill_counterparty_id     :integer
#  bill_id                  :integer
#  canceler_id              :integer
#  creator_id               :integer          not null
#  from_id                  :integer          not null
#  tp_id                    :string
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_bill_id                     (bill_id)
#  index_bill_payments_on_bill_idempotency_key        (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_context                     (context)
#  index_bill_payments_on_counterparty_notified_at    (counterparty_notified_at)
#  index_bill_payments_on_deliver_by_date             (deliver_by_date)
#  index_bill_payments_on_from_id_and_from_type       (from_id,from_type)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#  index_bill_payments_on_transaction_appeared_at     (transaction_appeared_at)
#  index_bill_payments_on_will_deliver                (will_deliver)
#
class BillPayment < ApplicationRecord
  CANCELED_STATUS = 'canceled'

  belongs_to :account
  belongs_to :bill, optional: true
  belongs_to :creator, class_name: 'User'
  belongs_to :bill_counterparty, optional: true
  belongs_to :canceler, polymorphic: true, optional: true
  belongs_to :from, polymorphic: true

  has_many :trans
  has_many :prediction_items, as: :source, dependent: :destroy
  has_one :transfer, as: :source

  validates_presence_of :amount_in_cents, :creator_id, :account_id

  before_create :set_bill_idempotency_key
  before_create :set_send_date
  before_save :set_send_date

  scope :not_canceled, -> { where(canceled_at: nil) }
  scope :unpaid, -> { where(transaction_appeared_at: nil) }
  scope :paid, -> { where.not(transaction_appeared_at: nil) }
  scope :eligible_for_transaction_association,
        -> { not_canceled.unpaid.where(context: 'billpay') }

  after_create :run_predictions
  after_update :update_prediction_data, if: :should_update_prediction_data?
  after_commit :instrument_save

  alias_attribute :error, :tp_error

  class << self
    def cull_extended_unpaid
      all
        .where(tp_status: [nil, 'pending'])
        .where('due_date <= ?', 4.months.ago)
        .update_all(tp_status: 'canceled')
    end

    def enqueue_eligible_for_processing
      all
        .where(send_date: Date.current)
        .pluck(:id)
        .map { |id| BillPayments::ProcessorJob.perform_later(id: id) }
    end

    def enqueue_eligible_for_expiry
      all
        .where(
          tp_status: 'canceled',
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

  def derived_send_date(d)
    d
  end

  def set_send_date(force_override: false)
    return if !force_override && send_date.present?
    unless bill_counterparty && bill_counterparty.payment_method.present?
      self.send_date = due_date
      return
    end

    self.send_date = derived_send_date(due_date)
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

    update(
      canceled_at: Time.now.utc,
      canceler: canceler,
      tp_status: 'canceled',
      bill_idempotency_key:
        bill_id ? "#{bill_idempotency_key}-canceled-#{Time.now.to_i}" : nil
    )
    bill.create_upcoming_payments if bill && bill&.active?
    true
  end

  def canceled?
    canceled_at.present?
  end

  def update_from_tp_data(data)
    update(
      tp_id: data.id,
      processed_at: Time.now.utc,
      tp_error: nil,
      tp_status: data.status,
      deliver_by_date: data.deliver_by_date
    )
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
            saved_change_to_transaction_appeared_at? ||
            saved_change_to_tp_status?
      )
    end
  end
end
