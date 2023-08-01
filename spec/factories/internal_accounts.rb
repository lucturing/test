# == Schema Information
#
# Table name: internal_accounts
#
#  id                              :bigint           not null, primary key
#  active                          :boolean          default(TRUE), not null
#  balances_updated_at             :datetime
#  bank_client                     :string           not null
#  key                             :string           not null
#  last_available_balance_in_cents :integer
#  last_current_balance_in_cents   :integer
#  mask                            :string
#  purpose                         :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  external_id                     :string
#
# Indexes
#
#  index_internal_accounts_on_active       (active)
#  index_internal_accounts_on_bank_client  (bank_client)
#  index_internal_accounts_on_external_id  (external_id) UNIQUE
#  index_internal_accounts_on_key          (key)
#
FactoryBot.define do
  factory :internal_account do
    bank_client { 'fbo' }
    key { 'funding-book-mirror' }
    purpose { 'To charge fees' }
    mask { '0100' }
    active { true }
    last_current_balance_in_cents { 10_000 }
    last_available_balance_in_cents { 10_000 }
    external_id { 'acct_123456' }

    trait :fee do
      purpose { 'To charge fees' }
      key { 'funding-book-mirror' }
    end
  end
end
