# == Schema Information
#
# Table name: referral_links
#
#  id                    :bigint           not null, primary key
#  admin_note            :string
#  consumed_at           :datetime
#  deactivated_at        :datetime
#  flag_level            :string
#  flagged_at            :datetime
#  last_snoozed_at       :datetime
#  max_conversion_count  :integer
#  owner_type            :string           not null
#  previously_flagged_at :datetime
#  slug                  :string           not null
#  snooze_until          :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  owner_id              :integer          not null
#  referral_offer_id     :integer          not null
#  team_id               :integer
#
# Indexes
#
#  by_deactivated_for_owner_idx                            (owner_id,owner_type,deactivated_at)
#  index_referral_links_on_consumed_at_and_deactivated_at  (consumed_at,deactivated_at)
#  index_referral_links_on_deactivated_at                  (deactivated_at)
#  index_referral_links_on_flagged_at                      (flagged_at)
#  index_referral_links_on_owner_id_and_owner_type         (owner_id,owner_type)
#  index_referral_links_on_owner_id_and_team_id            (owner_id,team_id) UNIQUE WHERE (team_id IS NOT NULL)
#  index_referral_links_on_referral_offer_id               (referral_offer_id)
#  index_referral_links_on_slug                            (slug) UNIQUE
#
class ReferralLink < ApplicationRecord
  include ApplicationHelper

  enum flag_level: {
         low_risk: 'low_risk',
         medium_risk: 'medium_risk',
         high_risk: 'high_risk'
       }

  belongs_to :referral_offer
  belongs_to :team, optional: true
  belongs_to :owner, polymorphic: true
  has_many :referral_logs

  delegate :referrer_payout_in_cents,
           :referred_payout_in_cents,
           :max_referrer_payout_in_cents,
           :card_title,
           :card_image_url,
           :card_description,
           :card_cta_copy,
           :card_text_color,
           :card_background_color,
           :code,
           to: :referral_offer

  validates_uniqueness_of :owner_id,
                          scope: :team_id,
                          conditions: -> { where.not(team_id: nil) }

  scope :active, -> { where(deactivated_at: nil, consumed_at: nil) }

  def max_conversion_limit
    max_conversion_count || referral_offer.max_conversion_count
  end

  def deactivate(reason: 'No reason given', fraud_suspected: false)
    update(deactivated_at: Time.current, admin_note: "Deactivated: #{reason}")
      .tap do |success|
      if success
        record_system_log(
          event: :referral_link_deactivated,
          message: 'Deactivated referral link',
          data: {
            reason: reason
          }
        )
        if owner.is_a?(User) && fraud_suspected
          ReferralMailer.deactivated_referral_link(recipient: owner).deliver
          AnalyticsEvent.create(
            user: owner,
            name: 'referral-interaction',
            data: {
              interaction: 'link-archived',
              referralLinkId: id
            }
          )
        end
      end
    end
  end

  def reactivate(reason: 'No reason given')
    return true unless deactivated?

    update(
      deactivated_at: nil,
      admin_note:
        "Reactivated on #{Time.current.strftime('%m/%d/%Y')}: #{reason}"
    ).tap do |success|
      if success
        record_system_log(
          event: :referral_link_reactivated,
          message:
            "Reactivated on #{Time.current.strftime('%m/%d/%Y')}: #{reason}",
          data: {
            reason: reason
          }
        )
        AnalyticsEvent.create(
          user: owner,
          name: 'referral-interaction',
          data: {
            interaction: 'link-reactivated',
            referralLinkId: id
          }
        )
      end
    end
  end

  def deactivated?
    deactivated_at.present?
  end

  def flag(level:, reason: 'No reason given')
    update(
      flagged_at: Time.current,
      flag_level: level,
      previously_flagged_at: flagged_at,
      admin_note: "ReferralLink flag level set to #{level}: #{reason}"
    ).tap do |success|
      if success && saved_change_to_flag_level
        record_system_log(
          event: :referral_link_flag_changed,
          message: "ReferralLink flag level set to #{level}: #{reason}",
          data: {
            flag_level: level,
            previous_flag_level: flag_level_previously_was,
            reason: reason
          }
        )
      end
    end
  end

  def snooze(until_time:, reason: 'No reason given')
    update(
      snooze_until: until_time,
      last_snoozed_at: Time.current,
      admin_note: "ReferralLink snoozed: #{reason}"
    ).tap do |success|
      if success
        record_system_log(
          event: :referral_link_flagging_snoozed,
          message: "ReferralLink snoozed: #{reason}",
          data: {
            flag_level: flag_level,
            reason: reason
          }
        )
      end
    end
  end

  def snoozed?
    return false if snooze_until.blank?

    Time.current < snooze_until
  end

  def share_url
    return nil if slug.blank?
    case referral_offer.code
    when ReferralOffer::SOLO_PASS
      route_to_content_hub("solo-pass-invite/#{slug}")
    when ReferralOffer::DEFAULT
      route_to_askzeta("invite/#{slug}")
    else
      nil
    end
  end

  def record_system_log(event:, message:, data: {})
    SystemLog.create(
      source: self,
      context: 'info',
      event: event,
      message: message,
      data: data
    )
  end
end
