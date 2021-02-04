# == Schema Information
#
# Table name: bill_payments
#
<<<<<<< HEAD
#  id                   :bigint           not null, primary key
#  amount_in_cents      :integer          not null
#  bill_idempotency_key :string
#  canceled_at          :datetime
#  canceler_type        :string
#  cashed_on            :date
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
=======
#  id                     :bigint           not null, primary key
#  amount_in_cents        :integer          not null
#  bill_idempotency_key   :string
#  canceled_at            :datetime
#  canceler_type          :string
#  cashed_on              :date
#  context                :string           default("billpay"), not null
#  deliver_by_date        :date
#  due_date               :date             not null
#  memo                   :string
#  original_send_date     :date
#  processed_at           :datetime
#  remediation_expired_at :datetime
#  send_date              :date             not null
#  tp_error               :string
#  tp_status              :string
#  will_deliver           :boolean          default(TRUE), not null
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :integer          not null
#  bill_counterparty_id   :integer
#  bill_id                :integer
#  canceler_id            :integer
#  creator_id             :integer          not null
#  tp_id                  :string
>>>>>>> 588170cc95b05a967c2ef3515e5c2db55d32f09d
#
# Indexes
#
#  index_bill_payments_on_account_id                  (account_id)
#  index_bill_payments_on_bill_counterparty_id        (bill_counterparty_id)
#  index_bill_payments_on_bill_id                     (bill_id)
#  index_bill_payments_on_bill_idempotency_key        (bill_idempotency_key) UNIQUE
#  index_bill_payments_on_canceled_at                 (canceled_at)
#  index_bill_payments_on_cashed_on                   (cashed_on)
<<<<<<< HEAD
=======
#  index_bill_payments_on_context                     (context)
>>>>>>> 588170cc95b05a967c2ef3515e5c2db55d32f09d
#  index_bill_payments_on_deliver_by_date             (deliver_by_date)
#  index_bill_payments_on_send_date_and_processed_at  (send_date,processed_at)
#  index_bill_payments_on_tp_id                       (tp_id)
#  index_bill_payments_on_tp_status                   (tp_status)
#  index_bill_payments_on_will_deliver                (will_deliver)
#
FactoryBot.define do
  factory :bill_payment do
    amount_in_cents { 100 }
    memo { 'MyString' }
    creator_id { 1 }
    send_date { Date.today + 1.day }
  end
end
