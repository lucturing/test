# == Schema Information
#
# Table name: referral_links
#
#  id                    :bigint           not null, primary key
#  admin_note            :datetime
#  deactivated_at        :datetime
#  flag_level            :string
#  flagged_at            :datetime
#  last_snoozed_at       :datetime
#  owner_type            :string           not null
#  previously_flagged_at :datetime
#  slug                  :string           not null
#  snooze_until          :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  owner_id              :integer          not null
#  referral_offer_id     :integer          not null
#
# Indexes
#
#  by_deactivated_for_owner_idx                     (owner_id,owner_type,deactivated_at)
#  index_referral_links_on_owner_id_and_owner_type  (owner_id,owner_type)
#  index_referral_links_on_referral_offer_id        (referral_offer_id)
#  index_referral_links_on_slug                     (slug) UNIQUE
#
class ReferralLink < ApplicationRecord
  include ApplicationHelper

  enum flag_level: {
         low_risk: 'low_risk',
         medium_risk: 'medium_risk',
         high_risk: 'high_risk'
       }

  belongs_to :referral_offer
  belongs_to :owner, polymorphic: true
  has_many :referral_logs

  delegate :referrer_payout_in_cents,
           :referred_payout_in_cents,
           :max_referrer_payout_in_cents,
           to: :referral_offer

  scope :active, -> { where(deactivated_at: nil) }

  def deactivate
    update(deactivated_at: Time.current)
  end

  def deactivated?
    deactivated_at.present?
  end

  def flag(level:)
    update(
      flagged_at: Time.current,
      flag_level: level,
      previously_flagged_at: flagged_at
    )
  end

  def snooze(until_time:)
    update(snooze_until: until_time, last_snoozed_at: Time.current)
  end

  def snoozed?
    return false if snooze_until.blank?

    Time.current < snooze_until
  end

  def share_url
    slug.present? ? route_to_askzeta("invite/#{slug}") : nil
  end
end
