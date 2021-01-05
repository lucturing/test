# == Schema Information
#
# Table name: bill_payments
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  bill_idempotency_key :string
#  canceled_at          :datetime
#  canceler_type        :integer
#  deliver_by_date      :date
#  due_date             :date             not null
#  memo                 :string
#  processed_at         :datetime
#  send_date            :date             not null
#  tp_error             :string
#  tp_status            :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer          not null
#  bill_counterparty_id :integer
#  bill_id              :integer
#  canceler_id          :integer
#  creator_id           :integer          not null
#  tp_id                :string
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_bill_id                     (bill_id)
#  index_bill_payments_on_bill_idempotency_key        (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_deliver_by_date             (deliver_by_date)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#
class BillPayment < ApplicationRecord
  ACH_BUFFER_DAYS = 3
  CHECK_BUFFER_DAYS = 10
  CANCELED_STATUS = 'canceled'

  belongs_to :account
  belongs_to :bill, optional: true
  belongs_to :creator, class_name: 'User'
  belongs_to :bill_counterparty, optional: true
  belongs_to :canceler, polymorphic: true, optional: true
  has_many :trans

  validates_presence_of :amount_in_cents, :creator_id, :account_id

  before_create :set_bill_idempotency_key
  before_create :set_send_date
  before_save :set_send_date

  def self.enqueue_eligible_for_update
    all.where(
      tp_status: %w[pending processing sent],
      created_at: 30.days.ago.beginning_of_day..Time.now.utc
    ).pluck(:id).map { |id| BillPayments::UpdaterJob.perform_later(id: id) }
  end

  def set_send_date
    return if send_date.present?
    unless bill_counterparty && bill_counterparty.payment_method.present?
      self.send_date = due_date
      return
    end

    self.send_date =
      if bill_counterparty.payment_method == 'ach'
        due_date - ACH_BUFFER_DAYS.days
      elsif bill_counterparty.payment_method == 'check'
        due_date - CHECK_BUFFER_DAYS.days
      end
  end

  def set_bill_idempotency_key
    self.bill_idempotency_key =
      if bill_id
        Digest::MD5.hexdigest("bill-#{bill_id}-date-#{due_date}")
      else
        SecureRandom.hex
      end
  end

  def mark_canceled(canceler:)
    return true if canceled?
    if tp_id
      response =
        Treasury::BillPayment.new.update(
          id: tp_id, params: { status: 'canceled' }
        )

      if response.data && response.data.status == 'canceled'
        update(
          canceled_at: Time.now.utc,
          canceler: canceler,
          tp_status: response.data.status
        )
      end
    else
      update(canceled_at: Time.now.utc, canceler: canceler)
    end
  end

  def update_from_tp
    return false unless tp_id
    response = Treasury::BillPayment.new.retrieve(id: tp_id)

    if response.data
      d = response.data
      update(tp_status: d.status, tp_error: d.error)
    end
  end

  def canceled?
    if tp_id
      canceled_at.present? && tp_status == CANCELED_STATUS
    else
      canceled_at.present?
    end
  end
end
