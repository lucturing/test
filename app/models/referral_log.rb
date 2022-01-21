# == Schema Information
#
# Table name: referral_logs
#
#  id                              :bigint           not null, primary key
#  actual_referrer_payout_in_cents :integer
#  converted_at                    :datetime
#  converted_full_at               :datetime
#  expired_at                      :datetime
#  expired_reason                  :string
#  flag_level                      :string
#  flagged_at                      :datetime
#  invalidated_at                  :datetime
#  invalidated_reason              :string
#  ip_address                      :string
#  os                              :string
#  previously_flagged_at           :datetime
#  process_on                      :date
#  processed_at                    :datetime
#  referred_payout_code            :string
#  referred_payout_in_cents        :integer
#  referrer_payout_cap_utilization :integer
#  referrer_payout_code            :string
#  referrer_payout_in_cents        :integer
#  token                           :string           not null
#  user_agent                      :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  referral_link_id                :integer          not null
#  referred_account_id             :integer
#  referred_payout_transaction_id  :integer
#  referred_user_id                :integer
#  referrer_payout_transaction_id  :integer
#
# Indexes
#
#  index_referral_logs_on_flagged_at                   (flagged_at)
#  index_referral_logs_on_invalidated_at               (invalidated_at)
#  index_referral_logs_on_process_on_and_processed_at  (process_on,processed_at)
#  index_referral_logs_on_referral_link_id             (referral_link_id)
#  index_referral_logs_on_referred_user_id             (referred_user_id)
#  index_referral_logs_on_token                        (token)
#  index_referral_logs_on_token_and_expired_at         (token,expired_at)
#  index_referral_logs_on_token_and_ip_address_and_os  (token,ip_address,os)
#
class ReferralLog < ApplicationRecord
  EARNED_STATUS = 'earned'
  EXPIRED_STATUS = 'expired'
  INVALIDATED_STATUS = 'invalid'
  PAYOUT_CANCELED = 'payout_canceled'
  PENDING_STATUS = 'pending'

  belongs_to :referral_link, inverse_of: :referral_logs
  has_one :referral_offer, through: :referral_link
  belongs_to :referred_user, class_name: 'User', optional: true
  belongs_to :referred_account, class_name: 'Account', optional: true
  belongs_to :referred_payout_transaction, class_name: 'Tran', optional: true
  belongs_to :referrer_payout_transaction, class_name: 'Tran', optional: true

  scope :not_expired, -> { where(expired_at: nil) }
  scope :impressions, -> { where(referred_user_id: nil) }
  scope :converted, -> { where.not(converted_at: nil) }
  scope :not_converted, -> { where(converted_at: nil) }
  scope :partially_converted, -> { converted.where(converted_full_at: nil) }
  scope :fully_converted, -> { where.not(converted_full_at: nil) }
  scope :not_processed, -> { where(processed_at: nil) }
  scope :claimed, -> { where.not(referred_user: nil) }
  scope :valid,
        -> {
          joins(:referral_link)
            .where(invalidated_at: nil)
            .where(referral_links: { deactivated_at: nil })
        }

  scope :eligible_for_processing, -> { valid.fully_converted.not_processed }
  scope :for_processing_on,
        ->(date) { eligible_for_processing.where(process_on: date) }
  scope :processed_on,
        ->(date) { where(processed_at: date.beginning_of_day..date.end_of_day) }

  # TODO: snapshot these values at the point of user conversion on this model b/c ReferralOffer is mutable.
  delegate :referred_payout_in_cents,
           :referrer_payout_in_cents,
           to: :referral_offer

  def self.owned_by(user_ids:)
    return none if user_ids.blank?

    joins(:referral_link)
      .where(referral_links: { owner_id: user_ids, owner_type: 'User' })
      .order(created_at: :desc)
  end

  def self.for_referred(user_ids:)
    return none if user_ids.blank?

    where(referred_user_id: user_ids).order(created_at: :desc)
  end

  def invalidate(reason:)
    update(invalidated_at: Time.current, invalidated_reason: reason)
  end

  def status
    return INVALIDATED_STATUS if invalidated_at.present?
    return EXPIRED_STATUS if expired_at.present?
    return PAYOUT_CANCELED if payout_canceled_at.present?
    return EARNED_STATUS if converted_full_at.present?
    PENDING_STATUS
  end

  def referred_name
    if referred_account.present?
      referred_account.users.map(&:first_name).join(' & ')
    elsif referred_user.present?
      referred_user.first_name
    end
  end

  def cancel_payout(reason:)
    update(payout_canceled_at: Time.current, payout_cancellation_reason: reason)
  end

  def invalid?
    invalidated_at.present?
  end

  def impression_expired?
    created_at +
      referral_offer.day_limit_from_impression_to_conversion_trigger.days <
      Date.current
  end

  def conversion_expired?
    return false if converted_at.blank?
    converted_at + referral_offer.day_limit_from_conversion_to_payout.days <
      Date.current
  end

  def referred_name
    if referred_account.present?
      referred_account.users.map(&:first_name).join(' & ')
    elsif referred_user.present?
      referred_user.first_name
    end
  end
end
