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
  belongs_to :user
  has_many :payment_digest_objects
  has_many :bill_payments,
           -> {
             joins(:bill_counterparty).where(
               context: [
                 PaySomeone::Query::CONTEXT,
                 PaySomeone::Query::BILL_CONTEXT
               ],
               bill_counterparties: {
                 payment_method: %w[ach check]
               }
             )
           },
           through: :payment_digest_objects,
           source_type: BillPayment.name,
           source: :payment

  has_many :transfers,
           -> { where(context: [PaySomeone::Query::CONTEXT]) },
           through: :payment_digest_objects,
           source_type: Transfer.name,
           source: :payment

  scope :undelivered, -> { where(delivered_at: nil) }

  def self.enqueue_ready_for_delivery
    undelivered
      .where(process_date: Date.current)
      .pluck(:id)
      .map { |id| Mailers::TransferDigestMailerJob.perform_later(id: id) }
  end

  def add_to_digest(payment)
    payment_digest_objects.create(payment: payment)
  end

  def payments
    (bill_payments + transfers)
      .sort_by(&:created_at)
      .map { |payment| Payment.new(payment: payment) }
  end

  def deliver
    return false if delivered_at
    TransferMailer.digest(digest: self).deliver if payments.present?
    update(delivered_at: Time.current)
  end
end
