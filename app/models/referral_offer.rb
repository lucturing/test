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
class ReferralOffer < ApplicationRecord
  has_many :referral_links
end
