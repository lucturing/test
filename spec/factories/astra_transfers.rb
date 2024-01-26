# == Schema Information
#
# Table name: astra_transfers
#
#  id                        :bigint           not null, primary key
#  amount_in_cents           :integer          not null
#  astra_settlement_reason   :string
#  astra_updated_at          :datetime
#  estimated_clearing_date   :datetime
#  failure_reason            :string
#  initiated_at              :datetime
#  payment_type              :string           not null
#  routine_name              :string
#  routine_type              :string
#  status                    :string           not null
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  astra_destination_id      :string           not null
#  astra_destination_user_id :string           not null
#  astra_id                  :string           not null
#  astra_routine_id          :integer
#  astra_source_id           :string           not null
#  client_correlation_id     :string
#  routine_id                :string
#
# Indexes
#
#  index_astra_transfers_on_astra_id          (astra_id) UNIQUE
#  index_astra_transfers_on_astra_routine_id  (astra_routine_id)
#
FactoryBot.define do
  factory :astra_transfer do
    astra_id { "MyString" }
    routine_type { "MyString" }
    routine_name { "MyString" }
    routine_id { "MyString" }
    client_correlation_id { "MyString" }
    astra_source_id { "MyString" }
    astra_destination_id { "MyString" }
    astra_destination_user_id { "MyString" }
    amount { 1.5 }
    payment_type { "MyString" }
    initiated_at { "2024-01-26 11:12:24" }
    astra_updated_at { "2024-01-26 11:12:24" }
    estimated_clearing_date { "2024-01-26 11:12:24" }
    astra_settlement_reason { "MyString" }
    failure_reason { "MyString" }
    status { "MyString" }
  end
end
