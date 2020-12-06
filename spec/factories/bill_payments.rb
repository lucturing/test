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
FactoryBot.define do
  factory :bill_payment do
    account_id { 1 }
    amount_in_cents { 1 }
    bill_counterparty_id { 1 }
    memo { "MyString" }
    creator_id { 1 }
    send_date { "2020-12-06" }
    processed_at { "2020-12-06 16:55:38" }
  end
end
