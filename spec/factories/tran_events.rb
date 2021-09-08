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
#  processed_at             :datetime
#  related_transfer_ids     :text             default([]), not null, is an Array
#  summary                  :string           not null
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
#  index_tran_events_on_external_id  (external_id) UNIQUE
#  index_tran_events_on_trace_id     (trace_id)
#  index_tran_events_on_tran_id      (tran_id)
#
FactoryBot.define do
  factory :tran_event do
    account_id { 1 }
    account_balance_in_cents { 1 }
    check_number { "MyString" }
    desc { "MyString" }
    fingerprint { "MyString" }
    summary { "MyString" }
    trace_id { "MyString" }
    extended_timestamp { "2021-09-08 16:56:01" }
    ach_id { "MyString" }
    book_id { "MyString" }
    billpay_payment_id { "MyString" }
    check_id { "MyString" }
    external_type { "MyString" }
    wire_id { "MyString" }
    external_id { "MyString" }
    type_source { "MyString" }
  end
end
