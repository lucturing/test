# == Schema Information
#
# Table name: bill_payments
#
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  canceled_at          :datetime
#  canceler_type        :integer
#  memo                 :string
#  processed_at         :datetime
#  send_date            :date             not null
#  tp_error             :string
#  tp_status            :string
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  account_id           :integer          not null
#  bill_counterparty_id :integer          not null
#  canceler_id          :integer
#  creator_id           :integer          not null
#  tp_id                :string
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#
class BillPayment < ApplicationRecord
  belongs_to :account
  belongs_to :creator, class_name: 'User'
  belongs_to :bill_counterparty

  validates_presence_of :amount_in_cents,
                        :creator_id,
                        :account_id,
                        :bill_counterparty_id

  def mark_canceled
    raise Exception.new('TO BE IMPLEMENTED')
  end
end
