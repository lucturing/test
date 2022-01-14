# == Schema Information
#
# Table name: referral_impressions
#
#  id                    :bigint           not null, primary key
#  converted_at          :datetime
#  expired_at            :datetime
#  expired_reason        :string
#  flag_level            :string
#  flagged_at            :datetime
#  full_conversion_at    :datetime
#  invalidated_at        :datetime
#  invalidated_reason    :string
#  ip_address            :string
#  os                    :string
#  previously_flagged_at :datetime
#  process_on            :date
#  processed_at          :datetime
#  token                 :string           not null
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  referral_link_id      :integer          not null
#  referred_account_id   :integer
#  referred_user_id      :integer
#
# Indexes
#
#  index_referral_impressions_on_flagged_at                   (flagged_at)
#  index_referral_impressions_on_invalidated_at               (invalidated_at)
#  index_referral_impressions_on_process_on_and_processed_at  (process_on,processed_at)
#  index_referral_impressions_on_referral_link_id             (referral_link_id)
#  index_referral_impressions_on_referred_user_id             (referred_user_id)
#  index_referral_impressions_on_token                        (token)
#  index_referral_impressions_on_token_and_expired_at         (token,expired_at)
#  index_referral_impressions_on_token_and_ip_address_and_os  (token,ip_address,os)
#
FactoryBot.define do
  factory :referral_impression do
    token { "MyString" }
    ip_address { "MyString" }
    os { "MyString" }
    referral_link_id { 1 }
    referred_user_id { 1 }
    referred_account_id { 1 }
    converted_at { "2022-01-14 16:47:04" }
    full_conversion_at { "2022-01-14 16:47:04" }
    invalidated_at { "2022-01-14 16:47:04" }
    invalidated_reason { "MyString" }
    expired_at { "2022-01-14 16:47:04" }
    expired_reason { "MyString" }
    process_on { "2022-01-14" }
    processed_at { "2022-01-14 16:47:04" }
    flagged_at { "2022-01-14 16:47:04" }
    flag_level { "MyString" }
    previously_flagged_at { "2022-01-14 16:47:04" }
  end
end
