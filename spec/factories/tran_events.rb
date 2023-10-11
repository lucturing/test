# == Schema Information
#
# Table name: tran_events
#
#  id                       :bigint           not null, primary key
#  account_balance_in_cents :integer
#  amount_in_cents          :integer          not null
#  check_number             :string
#  date                     :date             not null
#  desc                     :string
#  extended_timestamp       :datetime
#  external_type            :string           not null
#  fingerprint              :string
#  is_chargeback            :boolean          default(FALSE)
#  processed_at             :datetime
#  related_transfer_ids     :text             default([]), not null, is an Array
#  sardine_synced_at        :datetime
#  summary                  :string
#  type_source              :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  account_id               :integer          not null
#  ach_id                   :string
#  billpay_payment_id       :string
#  book_id                  :string
#  check_id                 :string
#  external_id              :string           not null
#  trace_id                 :string
#  tran_id                  :integer
#  wire_id                  :string
#
# Indexes
#
#  index_tran_events_on_account_id   (account_id)
#  index_tran_events_on_check_id     (check_id)
#  index_tran_events_on_external_id  (external_id) UNIQUE
#  index_tran_events_on_trace_id     (trace_id)
#  index_tran_events_on_tran_id      (tran_id)
#
FactoryBot.define do
  factory :tran_event do
    account { create(:account) }
    account_balance_in_cents { 10_000 }
    amount_in_cents { 100 }
    desc { 'some event' }
    fingerprint { SecureRandom.hex }
    summary { 'some event' }
    trace_id { SecureRandom.hex }
    extended_timestamp { Time.current }
    external_type { 'hold' }
    external_id { SecureRandom.hex }
    date { Date.current }

    trait :hold do
      external_type { TranEvent::HOLD_KEY }
    end
    trait :release do
      external_type { TranEvent::RELEASE_KEY }
    end
    trait :withdrawal do
      external_type { TranEvent::WITHDRAWAL_KEY }
    end
    trait :deposit do
      external_type { TranEvent::DEPOSIT_KEY }
    end
  end
end
