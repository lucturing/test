class BackfillReferralOfferContent < ActiveRecord::Migration[6.1]
  def change
    referral = ReferralOffer.find_by(name: 'Default User Referral')
    referral&.update(
      max_conversion_count: nil,
      card_title: 'Share Zeta, Get Cash',
      card_image_url: 'https://zeta-site-assets.s3.us-east-2.amazonaws.com/mobile-assets/referrals/personal-referral.svg',
      card_description_template: <<~DESC.squish,
        Refer a friend to Zeta and you can both earn a 
        {PAYOUT_AMOUNT} bonus (up to {MAX_PAYOUT_AMOUNT}). What's not to love 
        about that?
      DESC
      card_cta_copy: 'Earn that cash',
      card_text_color: 'FFFFFF',
      card_background_color: '195F53',
      code: 'default'
    )
  end
end
