# == Schema Information
#
# Table name: external_transactions
#
#  id                     :bigint           not null, primary key
#  amount_in_cents        :integer          not null
#  categories             :text             is an Array
#  date                   :date             not null
#  iso_currency_code      :string
#  location               :jsonb
#  merchant_name          :string
#  name                   :string           not null
#  payment_channel        :string
#  payment_meta           :jsonb
#  pending                :boolean          default(FALSE), not null
#  source_type            :string           not null
#  transaction_type       :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  account_id             :string
#  category_id            :string
#  pending_transaction_id :string
#  source_id              :integer          not null
#  transaction_id         :string           not null
#
# Indexes
#
#  external_tx_on_source_and_date                 (source_type,source_id,date)
#  external_tx_on_source_and_tx_id                (source_type,source_id,transaction_id)
#  index_external_transactions_on_date            (date)
#  index_external_transactions_on_transaction_id  (transaction_id) UNIQUE
#
FactoryBot.define do
  factory :external_transaction do
    source { create :counterparty }
    date { Date.current }
    amount_in_cents { rand(-100_000..100_000) }
    iso_currency_code { 'USD' }
    merchant_name { Faker::Games::DnD.monster }
    name { Faker::Games::DnD.melee_weapon }
    pending { false }
    transaction_type { 'charge' }
    transaction_id { SecureRandom.hex }
    categories { ['Home Improvement'] }
  end
end
