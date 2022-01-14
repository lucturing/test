# == Schema Information
#
# Table name: referral_offers
#
#  id                                              :bigint           not null, primary key
#  conversion_trigger                              :string           default("account_approved"), not null
#  day_limit_from_conversion_to_payout             :integer          default(60), not null
#  day_limit_from_impression_to_conversion_trigger :integer          default(30), not null
#  fraud_risk                                      :string           default("user"), not null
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
    name { "MyString" }
    referrer_payout_in_cents { 1 }
    referred_payout_in_cents { 1 }
    max_referrer_payout_in_cents { 1 }
    conversion_trigger { "MyString" }
    days_from_impression_to_conversion_trigger { 1 }
    payout_trigger { "MyString" }
    days_from_conversion_to_payout { 1 }
    fraud_monitoring_level { "MyString" }
  end
end
