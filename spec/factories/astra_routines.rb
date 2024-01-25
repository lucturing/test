# == Schema Information
#
# Table name: astra_routines
#
#  id                  :bigint           not null, primary key
#  active              :boolean          not null
#  amount_in_cents     :integer          not null
#  astra_created_at    :datetime         not null
#  astra_type          :string           not null
#  blocked             :boolean          not null
#  debit_fee_percent   :decimal(15, 2)   not null
#  name                :string           not null
#  payment_route       :string           not null
#  start_at            :datetime         not null
#  status              :string           not null
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  astra_id            :string           not null
#  destination_id      :string           not null
#  destination_user_id :string           not null
#  source_id           :string           not null
#  transfer_id         :integer
#
# Indexes
#
#  index_astra_routines_on_astra_id        (astra_id) UNIQUE
#  index_astra_routines_on_destination_id  (destination_id)
#  index_astra_routines_on_source_id       (source_id)
#  index_astra_routines_on_transfer_id     (transfer_id)
#
FactoryBot.define do
  factory :astra_routine do
    astra_id { "MyString" }
    status { "MyString" }
    name { "MyString" }
    amount_in_cents { 1 }
    source_id { "MyString" }
    destination_id { "MyString" }
    destination_user_id { "MyString" }
    start_at { "2024-01-25 16:51:26" }
    astra_created_at { "2024-01-25 16:51:26" }
    active { false }
    payment_route { "MyString" }
    astra_type { "MyString" }
    blocked { false }
    debit_fee_percent { "9.99" }
  end
end
