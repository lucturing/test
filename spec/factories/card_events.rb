# == Schema Information
#
# Table name: card_events
#
#  id                  :bigint           not null, primary key
#  amount_in_cents     :integer          not null
#  currency            :string
#  external_created_at :datetime
#  external_updated_at :datetime
#  message_type        :string           not null
#  network             :string
#  processor           :string
#  status              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  card_id             :bigint           not null
#  external_bank_id    :string
#  external_card_id    :string           not null
#  external_id         :string           not null
#  external_org_id     :string
#  merchant_id         :bigint           not null
#  trace_id            :string
#
# Indexes
#
#  index_card_events_on_card_id      (card_id)
#  index_card_events_on_external_id  (external_id) UNIQUE
#  index_card_events_on_merchant_id  (merchant_id)
#  index_card_events_on_trace_id     (trace_id)
#
FactoryBot.define do
  factory :card_event do
    merchant_id { 1 }
    external_id { "MyString" }
    trace_id { "MyString" }
    card_external_id { "MyString" }
    card_id { 1 }
    amount_in_cents { 1 }
    message_type { "MyString" }
    bank_external_id { "MyString" }
    org_external_id { "MyString" }
    currency { "MyString" }
    status { "MyString" }
    network { "MyString" }
    processor { "MyString" }
    external_created_at { "2021-09-07 15:04:58" }
    external_updated_at { "2021-09-07 15:04:58" }
  end
end
