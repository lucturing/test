# == Schema Information
#
# Table name: users
#
#  id                             :bigint           not null, primary key
#  active_card_limit_override     :integer
#  astra_access_token             :string
#  astra_access_token_expires_at  :datetime
#  astra_refresh_token            :string
#  astra_refresh_token_expires_at :datetime
#  astra_rejection_reasons        :text             default([]), not null, is an Array
#  astra_user_intent_status       :string
#  completed_onboarding_at        :datetime
#  demo                           :boolean          default(FALSE), not null
#  deprecated_features            :text             default([]), is an Array
#  email                          :string
#  failed_login_count             :integer          default(0)
#  failed_two_factor_code_count   :integer          default(0)
#  first_name                     :string
#  first_name_updated_at          :datetime
#  first_recent_failed_login_at   :datetime
#  fraud_synced_at                :datetime
#  is_cab                         :boolean          default(FALSE), not null
#  ivr_key_1                      :string
#  ivr_key_2                      :string
#  kyc_application_denied_at      :datetime
#  last_app_version               :integer
#  last_ip                        :string
#  last_name                      :string
#  legal_first_name               :string
#  locked_at                      :datetime
#  locked_by_type                 :string
#  login_locked_at                :datetime
#  onboarding_status              :string
#  pending_partner_date_of_birth  :date
#  pending_partner_first_name     :string
#  pending_partner_last_name      :string
#  pending_relationship_status    :string
#  phone_number                   :string
#  plaid_user_token               :string
#  preferences                    :jsonb            not null
#  previously_recorded_tp_ids     :jsonb            not null
#  reset_password_code            :integer
#  rotate_ivr_keys_at             :datetime
#  second_shutdown_notified_at    :datetime
#  seen_ftes                      :text             default([]), is an Array
#  sent_love_note_at              :datetime
#  shutdown_notified_at           :datetime
#  shutdown_notifier_type         :string
#  store_review_prompted_at       :datetime
#  team_name                      :string
#  timezone                       :string
#  two_factor_code                :string
#  two_factor_code_issued_at      :datetime
#  user_type                      :string           default("primary"), not null
#  verification_code              :integer
#  verified_at                    :datetime
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  archived_tp_id                 :string
#  archived_tp_person_id          :string
#  astra_id                       :string
#  astra_user_intent_id           :string
#  cached_global_id               :string
#  cohort_id                      :integer
#  concierge_id                   :integer
#  identity_id                    :string
#  last_seen_content_update_id    :integer
#  locked_by_id                   :integer
#  pfm_user_id                    :integer
#  plaid_user_id                  :string
#
# Indexes
#
#  index_users_on_archived_tp_id                  (archived_tp_id)
#  index_users_on_archived_tp_person_id           (archived_tp_person_id)
#  index_users_on_astra_id                        (astra_id) UNIQUE
#  index_users_on_astra_refresh_token_expires_at  (astra_refresh_token_expires_at)
#  index_users_on_cached_global_id                (cached_global_id)
#  index_users_on_cohort_id                       (cohort_id)
#  index_users_on_concierge_id                    (concierge_id)
#  index_users_on_email                           (email) UNIQUE
#  index_users_on_fraud_synced_at                 (fraud_synced_at)
#  index_users_on_identity_id                     (identity_id) UNIQUE
#  index_users_on_ivr_key_1                       (ivr_key_1)
#  index_users_on_ivr_key_2                       (ivr_key_2)
#  index_users_on_locked_at                       (locked_at)
#  index_users_on_pfm_user_id                     (pfm_user_id) UNIQUE
#  index_users_on_verified_at                     (verified_at)
#

FactoryBot.define do
  sequence :email do |n|
    "fake_user_#{n}@test.com"
  end

  # start at 1000000 and increment up
  sequence :phone_number do |n|
    num = 1 * (10**6) + n
    num.to_s
  end

  factory :user do
    first_name { Faker::Name.first_name }
    last_name { Faker::Name.last_name }
    email
    phone_number
    identity_id { SecureRandom.uuid }
    transient { account_bank_client { nil } }

    do_not_email_create { true }

    trait :with_partner do
      user_type { 'primary' }

      after(:create) do |u|
        partner = create(:user, user_type: 'partner')
        Relationship.create!(primary_user: u, user_ids: [u.id, partner.id])
      end
    end

    trait :with_profile do
      after(:create) do |u, e|
        u.profile.update!(
          attributes_for(:profile).merge(ssn_token: "tkn_#{SecureRandom.hex}")
        )
      end
    end

    trait :with_account do
      after(:create) do |u, e|
        account =
          create(
            :account,
            owners: [u, u.onboarding_partner].compact,
            **{ bank_client: e.account_bank_client }.compact
          )
      end
    end

    trait :registered_with_astra do
      astra_access_token { SecureRandom.hex }
      astra_access_token_expires_at { 1.day.from_now }
      astra_id { SecureRandom.hex }
      astra_refresh_token { SecureRandom.hex }
      astra_refresh_token_expires_at { 1.day.from_now }
      astra_user_intent_id { SecureRandom.hex }
    end
  end
end
