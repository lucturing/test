# == Schema Information
#
# Table name: internal_account_trans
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
#  related_transfer_ids     :text             default([]), not null, is an Array
#  summary                  :string
#  type_source              :string
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  ach_id                   :string
#  billpay_payment_id       :string
#  book_id                  :string
#  check_id                 :string
#  external_id              :string           not null
#  internal_account_id      :integer          not null
#  trace_id                 :string
#  wire_id                  :string
#
# Indexes
#
#  iat_account_and_external_lookup              (internal_account_id,external_id)
#  index_internal_account_trans_on_external_id  (external_id)
#  index_internal_account_trans_on_trace_id     (trace_id)
#
FactoryBot.define do
  factory :internal_account_tran do
    account_balance_in_cents { 1 }
    amount_in_cents { 1 }
    check_number { "MyString" }
    date { "2022-02-03" }
    desc { "MyString" }
    extended_timestamp { "2022-02-03 13:57:33" }
    external_type { "MyString" }
    fingerprint { "MyString" }
    related_transfer_ids { "MyText" }
    summary { "MyString" }
    type_source { "MyString" }
    internal_account_id { 1 }
    ach_id { "MyString" }
    billpay_payment_id { "MyString" }
    book_id { "MyString" }
    check_id { "MyString" }
    external_id { "MyString" }
    trace_id { "MyString" }
    wire_id { "MyString" }
  end
end
