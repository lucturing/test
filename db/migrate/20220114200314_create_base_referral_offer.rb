class CreateBaseReferralOffer < ActiveRecord::Migration[6.1]
  def change
    ReferralOffer.create(
      name: 'Default User Referral',
      referrer_payout_in_cents: 2500,
      referred_payout_in_cents: 2500,
      max_referrer_payout_in_cents: 1000000,
      conversion_trigger: 'account_approved',
      payout_trigger: 'first_direct_deposit',
      day_limit_from_impression_to_conversion_trigger: 30,
      day_limit_from_conversion_to_payout: 60,
      fraud_risk: 'user'
    )
  end
end
