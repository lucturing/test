# == Schema Information
#
# Table name: counterparties
#
#  id                                   :bigint           not null, primary key
#  account_type                         :string           not null
#  astra_address_verified               :boolean          default(FALSE)
#  astra_interchange_category           :string
#  astra_pull_enabled                   :boolean          default(FALSE)
#  astra_push_enabled                   :boolean          default(FALSE)
#  astra_removed                        :boolean          default(FALSE)
#  astra_status                         :string
#  balances_supported                   :boolean
#  bank_city                            :string
#  bank_name                            :string
#  bank_postal_code                     :string
#  bank_state                           :string
#  bank_street_line_1                   :string
#  bank_street_line_2                   :string
#  blacklisted_at                       :datetime
#  cached_routing_number                :string
#  city                                 :string
#  context                              :string           default("transfer"), not null
#  deleted_at                           :datetime
#  email                                :string
#  encrypted_account_number             :string
#  expiration_date                      :date
#  identity_passed                      :boolean          default(FALSE), not null
#  internal_notes                       :string
#  last_available_balance               :integer          default(0), not null
#  last_balance_updates_at              :datetime
#  last_current_balance                 :integer          default(0), not null
#  linked                               :boolean          default(TRUE), not null
#  mask                                 :string
#  name                                 :string
#  name_on_account                      :string           not null
#  payment_method                       :string           default("ach")
#  plaid_access_token                   :string
#  plaid_client                         :string
#  plaid_data_first_load_at             :datetime
#  plaid_historical_update_completed_at :datetime
#  plaid_institution_name               :string
#  plaid_link_offline                   :boolean          default(FALSE), not null
#  plaid_provided_balance               :boolean          default(FALSE), not null
#  plaid_public_token                   :string
#  plaid_status                         :string
#  plaid_supported_products             :text             default([]), is an Array
#  plaid_verification_expired_at        :datetime
#  plaid_verification_status            :string
#  postal_code                          :string
#  risk_score                           :string
#  risk_updated_at                      :datetime
#  sardine_initially_synced_at          :datetime
#  sardine_status                       :string
#  sardine_synced_at                    :datetime
#  scope                                :string           default("personal")
#  state                                :string
#  street_line_1                        :string
#  street_line_2                        :string
#  tokenized_card_number                :string
#  tokenized_card_security_code         :string
#  zeta_identity_assessment             :string           default("unknown"), not null
#  created_at                           :datetime         not null
#  updated_at                           :datetime         not null
#  account_id                           :integer
#  archived_tp_id                       :string
#  astra_id                             :string
#  creator_id                           :integer          not null
#  deleted_by_id                        :integer
#  plaid_account_id                     :string
#  plaid_institution_id                 :string
#  plaid_webhook_id                     :string
#  risk_overrider_id                    :integer
#
# Indexes
#
#  cp_astra_unique                                        (astra_id,creator_id,deleted_at) UNIQUE
#  index_counterparties_on_account_id                     (account_id)
#  index_counterparties_on_account_id_and_context         (account_id,context) UNIQUE
#  index_counterparties_on_archived_tp_id                 (archived_tp_id)
#  index_counterparties_on_astra_id                       (astra_id)
#  index_counterparties_on_astra_status                   (astra_status)
#  index_counterparties_on_blacklisted_at                 (blacklisted_at)
#  index_counterparties_on_cached_routing_number          (cached_routing_number)
#  index_counterparties_on_context                        (context)
#  index_counterparties_on_creator_id                     (creator_id)
#  index_counterparties_on_deleted_at                     (deleted_at)
#  index_counterparties_on_encrypted_account_number       (encrypted_account_number)
#  index_counterparties_on_identity_passed                (identity_passed)
#  index_counterparties_on_last_balance_updates_at        (last_balance_updates_at)
#  index_counterparties_on_linked                         (linked)
#  index_counterparties_on_payment_method                 (payment_method)
#  index_counterparties_on_plaid_access_token             (plaid_access_token)
#  index_counterparties_on_plaid_account_id               (plaid_account_id)
#  index_counterparties_on_plaid_verification_expired_at  (plaid_verification_expired_at)
#  index_counterparties_on_risk_score                     (risk_score)
#  index_counterparties_on_sardine_synced_at              (sardine_synced_at)
#  index_counterparties_on_zeta_identity_assessment       (zeta_identity_assessment)
#

FactoryBot.define do
  factory :counterparty do
    transient { bank_client { Vault::Client::TP_FBO_KEY } }
    name_on_account { 'Fake Name' }
    name { Faker::Company.name }
    account_type { 'checking' }
    mask { '1234' }
    creator { create(:user) }

    trait :plaid do
      plaid_institution_name { Faker::Company.name }
      plaid_institution_id { "ins_#{SecureRandom.hex(3)}" }
      plaid_verification_status { 'verified' }
      plaid_public_token { "pub_token_#{SecureRandom.hex(3)}" }
      plaid_access_token { "access_token_#{SecureRandom.hex(3)}" }
      plaid_account_id { "acct_#{SecureRandom.hex(3)}" }
      plaid_client { Counterparty::DEFAULT_PLAID_CLIENT }
      plaid_data_first_load_at { Time.current }
    end

    trait :ach do
      payment_method { 'ach' }
    end

    trait :astra do
      name { "#{creator.first_name.possessive} Card" }
      payment_method { 'card' }
      context { Transfer::ASTRA_KEY }
      astra_id { SecureRandom.hex(3) }
      astra_status { 'approved' }
    end

    trait :check do
      payment_method { 'check' }
      street_line_1 { Faker::Address.street_address }
      street_line_2 { nil }
      city { Faker::Address.city }
      state { Faker::Address.state_abbr }
      postal_code { Faker::Address.zip }
    end

    trait :wire do
      payment_method { 'wire' }
      bank_name { Faker::Bank.name }

      bank_street_line_1 { Faker::Address.street_address }
      bank_street_line_2 { nil }
      bank_city { Faker::Address.city }
      bank_state { Faker::Address.state_abbr }
      bank_postal_code { Faker::Address.zip }

      street_line_1 { Faker::Address.street_address }
      street_line_2 { nil }
      city { Faker::Address.city }
      state { Faker::Address.state_abbr }
      postal_code { Faker::Address.zip }
    end

    after(:create) do |cp, e|
      cp.accessible_counterparties.create(
        user: cp.creator,
        added_by_id: cp.creator_id
      )
      [
        Vault::Client::TP_FBO_KEY,
        Vault::Client::TP_MISER_KEY
      ].map do |bank_client|
        create(
          :external_key,
          token: SecureRandom.hex,
          client: bank_client,
          scope: ExternalKey::DEFAULT_SCOPE,
          source: cp
        )
      end
    end
  end
end
