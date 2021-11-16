# == Schema Information
#
# Table name: card_events
#
#  id                       :bigint           not null, primary key
#  amount_in_cents          :integer          not null
#  atm_network              :string
#  atm_network_fee_in_cents :integer
#  currency                 :string
#  external_created_at      :datetime
#  external_updated_at      :datetime
#  message_type             :string           not null
#  network                  :string
#  processor                :string
#  status                   :string           not null
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  card_id                  :bigint           not null
#  external_bank_id         :string
#  external_card_id         :string           not null
#  external_id              :string           not null
#  external_org_id          :string
#  merchant_id              :bigint           not null
#  trace_id                 :string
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
    trace_id { 'MyString' }
    amount_in_cents { rand(1000...100_00) }
    message_type { 'auth-request' }
    status { 'approved' }
    association(:card)
    external_card_id { "card_#{SecureRandom.hex}" }
    external_id { "cnm_#{SecureRandom.hex}" }
    merchant_id { 1 }
  end
end
