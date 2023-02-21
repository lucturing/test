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
class ReferralOffer < ApplicationRecord
  DEFAULT = 'default'
  SOLO_PASS = 'solo_pass'

  has_many :referral_links

  def max_payout_in_dollars
    '$%.2f' % (max_referrer_payout_in_cents / 100.0)
  end

  def referrer_payout_in_dollars
    '$%.2f' % (referrer_payout_in_cents / 100.0)
  end

  def card_description
    card_description_template&.gsub(/\{[A-Z_]+\}/) do |match|
      case match
      when '{PAYOUT_AMOUNT}'
        referrer_payout_in_dollars
      when '{MAX_PAYOUT_AMOUNT}'
        max_payout_in_dollars
      else
        ''
      end
    end
  end
end
