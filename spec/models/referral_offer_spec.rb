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
require 'rails_helper'

RSpec.describe ReferralOffer, type: :model do
  describe '#card_description' do
    let(:offer) { create :referral_offer }

    it 'returns whats expected' do
      offer.update(card_description_template: 'You rule bru')
      expect(offer.card_description).to eq('You rule bru')
    end

    it 'interpolates variables if known' do
      offer.update(
        referrer_payout_in_cents: 20_00,
        max_referrer_payout_in_cents: 250_00,
        card_description_template:
          'You can get {PAYOUT_AMOUNT}, with a max of up to {MAX_PAYOUT_AMOUNT}'
      )
      expect(offer.card_description).to eq(
        'You can get $20.00, with a max of up to $250.00'
      )
    end
  end
end
