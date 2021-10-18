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
FactoryBot.define do
  factory :bill_payment do
    amount_in_cents { 100 }
    memo { 'MyString' }
    association(:creator, factory: :user)
    association(:account)
    from { create :account }
    bill_counterparty do
      create :bill_counterparty, creator: creator, account: from
    end
    send_date { Date.current + 1.day }
    due_date { Date.current + 1.week }

    trait :check do
      bill_counterparty do
        create(
          :bill_counterparty,
          creator: creator,
          street_address_1: '123 Main St.',
          account: creator.main_account,
          tp_id: SecureRandom.hex
        )
      end
    end
  end
end
