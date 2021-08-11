# == Schema Information
#
# Table name: payment_digests
#
#  id           :bigint           not null, primary key
#  delivered_at :datetime
#  process_date :date
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  user_id      :bigint           not null
#
# Indexes
#
#  index_payment_digests_on_process_date_and_user_id  (process_date,user_id) UNIQUE
#  index_payment_digests_on_user_id                   (user_id)
#
# Foreign Keys
#
#  fk_rails_...  (user_id => users.id)
#
class PaymentDigest < ApplicationRecord
  Payment =
    Struct.new(
      :amount_in_cents,
      :to_name,
      :from_name,
      :type,
      :memo,
      :send_date,
      :est_arrival_date
    )

  belongs_to :user
  has_many :payment_digest_objects
  has_many :bill_payments,
           through: :payment_digest_objects,
           source_type: BillPayment.name,
           source: :payment
  has_many :transfers,
           through: :payment_digest_objects,
           source_type: Transfer.name,
           source: :payment

  def payments
    (bill_payments + transfers)
      .sort_by(&:created_at)
      .map do |payment|
        Payment.new(
          payment.amount_in_cents,
          if payment.is_a?(BillPayment)
            payment.bill_counterparty&.name
          else
            payment.to.name
          end,
          payment.from.nickname,
          if payment.is_a?(BillPayment)
            'Check'
          else
            payment.wire? ? 'Wire' : 'ACH'
          end,
          payment.try(:memo) || payment.try(:notes),
          payment.try(:send_date) || payment.try(:process_on),
          payment.completion_estimate
        )
      end
  end
end
