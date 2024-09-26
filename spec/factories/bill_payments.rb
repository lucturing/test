# == Schema Information
#
# Table name: bill_payments
#
#  id                                :bigint           not null, primary key
#  amount_in_cents                   :integer          not null
#  bill_idempotency_key              :string
#  canceled_at                       :datetime
#  canceler_type                     :string
#  context                           :string           default("billpay"), not null
#  counterparty_notified_at          :datetime
#  deprecated_deliver_by_date        :date
#  deprecated_from_type              :string
#  deprecated_original_send_date     :date
#  deprecated_remediation_expired_at :datetime
#  deprecated_send_date              :date
#  deprecated_tp_error               :string
#  deprecated_tp_status              :string
#  deprecated_will_deliver           :boolean          default(TRUE)
#  due_date                          :date             not null
#  error_message                     :string
#  memo                              :string
#  original_due_date                 :datetime
#  payable                           :boolean          default(FALSE)
#  processed_at                      :datetime
#  source_synced_at                  :datetime
#  status                            :string           default("pending")
#  transaction_appeared_at           :date
#  user_edited_amount                :boolean          default(FALSE)
#  user_edited_due_date              :boolean          default(FALSE), not null
#  user_edited_status                :boolean          default(FALSE)
#  user_skipped_at                   :datetime
#  created_at                        :datetime         not null
#  updated_at                        :datetime         not null
#  account_id                        :integer          not null
#  bill_id                           :integer
#  canceler_id                       :integer
#  deprecated_bill_counterparty_id   :integer
#  deprecated_creator_id             :integer
#  deprecated_from_id                :integer
#  deprecated_tp_id                  :string
#  skipped_by_id                     :bigint
#
# Indexes
#
#  index_bill_payments_on_account_id                (account_id)
#  index_bill_payments_on_bill_id                   (bill_id)
#  index_bill_payments_on_bill_idempotency_key      (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_bills_with_info_fields    (canceled_at,status,transaction_appeared_at,due_date)
#  index_bill_payments_on_canceled_at               (canceled_at)
#  index_bill_payments_on_context                   (context)
#  index_bill_payments_on_counterparty_notified_at  (counterparty_notified_at)
#  index_bill_payments_on_due_date                  (due_date)
#  index_bill_payments_on_original_due_date         (original_due_date)
#  index_bill_payments_on_payable                   (payable)
#  index_bill_payments_on_skipped_by_id             (skipped_by_id)
#  index_bill_payments_on_status                    (status)
#  index_bill_payments_on_transaction_appeared_at   (transaction_appeared_at)
#
FactoryBot.define do
  factory :bill_payment do
    amount_in_cents { 100 }
    memo { 'MyString' }
    association(:account)
    due_date { Date.current + 1.week }

    trait :with_bill do
      bill do
        create(
          :bill,
          :manual,
          :skip_payment_creation,
          account:,
          amount_in_cents:
        )
      end
    end

    trait :skipped do
      user_skipped_at { Time.current }
      skipped_by { bill&.creator || account.users.last }
      status { BillPayment.statuses[:skipped] }
    end

    trait :canceled do
      canceled_at { Time.current }
      canceler { bill&.creator || account.users.last }
      status { BillPayment.statuses[:canceled] }
    end

    trait :paid do
      transaction_appeared_at { Time.current }
      trans do
        create_list(
          :tran,
          1,
          bank_timestamp: transaction_appeared_at,
          occurred_at: transaction_appeared_at
        )
      end
      status { BillPayment.statuses[:completed] }
    end

    trait :errored do
      error_message { 'Ruh-roh' }
      status { BillPayment.statuses[:errored] }
    end

    trait :payable do
      payable { true }
    end
  end
end
