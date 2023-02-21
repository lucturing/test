# == Schema Information
#
# Table name: referral_offers
#
#  id                                              :bigint           not null, primary key
#  card_background_color                           :string
#  card_cta_copy                                   :string
#  card_description_template                       :string
#  card_image_url                                  :string
#  card_text_color                                 :string
#  card_title                                      :string
#  code                                            :string           default("unset"), not null
#  conversion_trigger                              :string           default("account_approved"), not null
#  day_limit_from_conversion_to_payout             :integer          default(60), not null
#  day_limit_from_impression_to_conversion_trigger :integer          default(30), not null
#  fraud_risk                                      :string           default("user"), not null
#  max_conversion_count                            :integer
#  max_referrer_payout_in_cents                    :integer          default(0), not null
#  name                                            :string           not null
#  payout_trigger                                  :string           default("first_direct_deposit"), not null
#  referred_payout_in_cents                        :integer          default(0), not null
#  referrer_payout_in_cents                        :integer          default(0), not null
#  created_at                                      :datetime         not null
#  updated_at                                      :datetime         not null
#
FactoryBot.define do
  factory :referral_offer do
    name { Faker::Company.catch_phrase }
    code { ::ReferralOffer::DEFAULT }
    referred_payout_in_cents { rand(1_00..50_00) }
    referrer_payout_in_cents { rand(1_00..50_00) }
    max_referrer_payout_in_cents { 1_000_00 }
    day_limit_from_impression_to_conversion_trigger { rand(10_00..60_00) }
    day_limit_from_conversion_to_payout { rand(10_00..60_00) }
    max_conversion_count { 'a referrul' }
    card_background_color { 'FFF' }
    card_description_template do
      'Tell everyone: {PAYOUT_AMOUNT} is urs if u do'
    end
  end
end
