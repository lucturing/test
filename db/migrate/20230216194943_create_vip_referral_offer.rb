class CreateVipReferralOffer < ActiveRecord::Migration[6.1]
  def change
    ::ReferralOffer.create(
      card_background_color: 'F1E08A',
      card_cta_copy: 'Share your pass',
      card_description_template:
        'As a Zeta VIP, you have access to one Solo Pass. Share it with a friend to give them exclusive access to a Zeta personal account.',
      card_image_url:
        'https://zeta-site-assets.s3.us-east-2.amazonaws.com/mobile-assets/referrals/solo-pass.svg',
      card_text_color: '0D342D',
      card_title: 'Your Solo Pass',
      code: 'solo_pass',
      conversion_trigger: 'account_approved',
      day_limit_from_impression_to_conversion_trigger: 30,
      day_limit_from_conversion_to_payout: 60,
      fraud_risk: 'user',
      max_conversion_count: 3,
      max_referrer_payout_in_cents: 0,
      name: 'Solo Pass',
      payout_trigger: 'none',
      referred_payout_in_cents: 0,
      referrer_payout_in_cents: 0
    )
  end
end
