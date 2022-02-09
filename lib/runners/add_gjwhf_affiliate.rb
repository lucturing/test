offer =
  ReferralOffer.create(
    name: 'Girls Just Want to Have Funds Initial Offer',
    referrer_payout_in_cents: 0,
    referred_payout_in_cents: 2500,
    max_referrer_payout_in_cents: 0,
    conversion_trigger: 'account_approved',
    payout_trigger: 'manual',
    day_limit_from_impression_to_conversion_trigger: 30,
    day_limit_from_conversion_to_payout: 60,
    fraud_risk: 'affiliate'
  )
Referrals::CreateAffiliate.new(
  offer: offer,
  name: 'Girls Just Want to Have Funds',
  slug: 'girls'
).process
