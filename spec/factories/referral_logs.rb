# == Schema Information
#
# Table name: referral_logs
#
#  id                              :bigint           not null, primary key
#  actual_referrer_payout_in_cents :integer
#  converted_at                    :datetime
#  converted_full_at               :datetime
#  expired_at                      :datetime
#  expired_reason                  :string
#  flag_level                      :string
#  flagged_at                      :datetime
#  invalidated_at                  :datetime
#  invalidated_reason              :string
#  ip_address                      :string
#  os                              :string
#  previously_flagged_at           :datetime
#  process_on                      :date
#  processed_at                    :datetime
#  referred_payout_code            :string
#  referred_payout_in_cents        :integer
#  referrer_payout_cap_utilization :integer
#  referrer_payout_code            :string
#  referrer_payout_in_cents        :integer
#  token                           :string           not null
#  user_agent                      :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  referral_link_id                :integer          not null
#  referred_account_id             :integer
#  referred_payout_transaction_id  :integer
#  referred_user_id                :integer
#  referrer_payout_transaction_id  :integer
#
# Indexes
#
#  for_processing_on_index                                 (invalidated_at,expired_at,converted_full_at,processed_at,process_on)
#  index_referral_logs_on_expired_at_and_referred_user_id  (expired_at,referred_user_id)
#  index_referral_logs_on_flagged_at                       (flagged_at)
#  index_referral_logs_on_invalidated_at                   (invalidated_at)
#  index_referral_logs_on_process_on_and_processed_at      (process_on,processed_at)
#  index_referral_logs_on_referral_link_id                 (referral_link_id)
#  index_referral_logs_on_referred_user_id                 (referred_user_id)
#  index_referral_logs_on_token                            (token)
#  index_referral_logs_on_token_and_expired_at             (token,expired_at)
#  index_referral_logs_on_token_and_ip_address_and_os      (token,ip_address,os)
#  partially_converted_index                               (expired_at,converted_at,converted_full_at)
#
FactoryBot.define do
  factory :referral_log do
    transient { referrer { nil } }

    token { SecureRandom.uuid }
    association(:referral_link)

    trait :claimed do
      association(:referred_user, factory: :user)
    end

    trait :converted do
      claimed
      converted_at { Time.current }
      referred_account { create(:account) }
      referred_user { referred_account.primary_user }
    end

    trait :converted_full do
      converted
      converted_full_at { Time.current }
    end

    trait :expired do
      expired_at { Time.current }
    end

    trait :invalid do
      invalidated_at { Time.current }
    end

    trait :deactivated_link do
      association(:referral_link, deactivated_at: Time.current)
    end

    trait :consumed_link do
      association(:referral_link, consumed_at: Time.current)
    end

    trait :processed do
      processed_at { Time.current }
    end

    trait :earned do
      converted_full
      processed
      referrer_payout_code { ReferralLog::EARNED_STATUS }
    end

    after(:build) do |log, eval|
      log.referral_link.update(owner: eval.referrer) if eval.referrer.present?
    end
  end
end
