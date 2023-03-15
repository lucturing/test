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
#  for_processing_on_index                                 (invalidated_at,expired_at,converted_full_at,processed_at,process_on)
#  index_referral_logs_on_expired_at_and_referred_user_id  (expired_at,referred_user_id)
#  index_referral_logs_on_flagged_at                       (flagged_at)
#  index_referral_logs_on_invalidated_at                   (invalidated_at)
#  index_referral_logs_on_process_on_and_processed_at      (process_on,processed_at)
#  index_referral_logs_on_referral_link_id                 (referral_link_id)
#  index_referral_logs_on_referred_user_id                 (referred_user_id)
#  index_referral_logs_on_token                            (token)
#  index_referral_logs_on_token_and_expired_at             (token,expired_at)
#  index_referral_logs_on_token_and_ip_address_and_os      (token,ip_address,os)
#  partially_converted_index                               (expired_at,converted_at,converted_full_at)
#
class ReferralLog < ApplicationRecord
  EARNED_STATUS = 'earned'
  EXPIRED_STATUS = 'expired'
  INVALIDATED_STATUS = 'invalid'
  PARTIAL_STATUS = 'partial_payout'
  MAXED_OUT_STATUS = 'maxed_out'
  PENDING_STATUS = 'pending'

  PAYOUT_CODES = [
    EARNED_STATUS,
    EXPIRED_STATUS,
    INVALIDATED_STATUS,
    PARTIAL_STATUS,
    MAXED_OUT_STATUS
  ].freeze

  enum flag_level: {
         low_risk: 'low_risk',
         medium_risk: 'medium_risk',
         high_risk: 'high_risk'
       }

  belongs_to :referral_link, inverse_of: :referral_logs
  has_one :referral_offer, through: :referral_link
  belongs_to :referred_user, class_name: 'User', optional: true
  belongs_to :referred_account, class_name: 'Account', optional: true
  belongs_to :referred_payout_transaction, class_name: 'Tran', optional: true
  belongs_to :referrer_payout_transaction, class_name: 'Tran', optional: true

  validates :referrer_payout_code, inclusion: PAYOUT_CODES, allow_nil: true
  validates :referred_payout_code, inclusion: PAYOUT_CODES, allow_nil: true

  after_save :snapshot_offer_terms, if: :should_snapshot?
  after_commit :update_user_trackers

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
            .merge(ReferralLink.active)
        }

  scope :eligible_for_processing, -> { valid.fully_converted.not_processed }
  scope :for_processing_on,
        ->(date) { eligible_for_processing.where(process_on: date) }
  scope :processed_on,
        ->(date) { where(processed_at: date.beginning_of_day..date.end_of_day) }

  scope :unflagged, -> { where(flagged_at: nil) }

  after_save :notify_on_conversion, if: :saved_change_to_converted_at?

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

  # Useful for CX; not user-facing.
  def self.payout_code_explanation(code)
    case code
    when INVALIDATED_STATUS
      'This referral has been marked invalid or deactivated.'
    when EARNED_STATUS
      'This referral was paid out in full.'
    when PARTIAL_STATUS
      "This referral was partially paid out due to the active offer's payout maximum."
    when MAXED_OUT_STATUS
      "This referral was not paid out due to the active offer's payout maximum."
    when EXPIRED_STATUS
      'This referral has expired.'
    else
      'No payout code is present.'
    end
  end

  def update_user_trackers
    if referral_link.owner.is_a?(User)
      Users::HiveSubscribeJob
        .set(wait_until: 1.minute.from_now)
        .perform_later(id: referral_link.owner.id, segments: ['referral'])
    end
  end

  def invalidate(reason:)
    update(
      invalidated_at: Time.current,
      invalidated_reason: reason,
      referred_payout_code: INVALIDATED_STATUS,
      referrer_payout_code: INVALIDATED_STATUS
    )
  end

  def flag(level:)
    update(flagged_at: Time.current, flag_level: level)
  end

  def referrer_status
    return INVALIDATED_STATUS if invalid?
    return EXPIRED_STATUS if expired_at?
    return PENDING_STATUS unless processed_at?

    referrer_payout_code
  end

  def referrer_name
    case referral_link.owner
    when User
      referral_link.owner.first_name
    when Affiliate
      referral_link.owner.name
    end
  end

  def referred_name
    if referred_account.present?
      referred_account.users.map(&:first_name).join(' & ')
    elsif referred_user.present?
      referred_user.first_name || 'A new referral'
    else
      'A new referral'
    end
  end

  def payout_cancellation_reason
    case referrer_payout_code
    when MAXED_OUT_STATUS
      "You've maxed out on your referrals."
    else
      nil
    end
  end

  def cancel_payout(code: MAXED_OUT_STATUS)
    update(referrer_payout_code: code)
  end

  def invalid?
    invalidated_at.present?
  end

  def impression_expired?
    return false if converted_at?
    created_at +
      referral_offer.day_limit_from_impression_to_conversion_trigger.days <
      Date.current
  end

  def conversion_expired?
    return false if converted_at.blank?
    converted_at + referral_offer.day_limit_from_conversion_to_payout.days <
      Date.current
  end

  def should_snapshot?
    (referrer_payout_in_cents.blank? || referred_payout_in_cents.blank?) &&
      referred_user_id.present? && saved_change_to_referred_user_id?
  end

  def snapshot_offer_terms
    update(
      referrer_payout_in_cents: referral_offer.referrer_payout_in_cents,
      referred_payout_in_cents: referral_offer.referred_payout_in_cents
    )
  end

  def notify_on_conversion
    return unless referral_link.owner.is_a?(User)
    return if referral_link.referral_offer.payout_trigger === 'none'

    if converted_at? && referred_account_id.present?
      ActivityEvent.create(
        user: referral_link.owner,
        event: Activity::Referrals::ReferralConverted::EVENT,
        meta: {
          id: id
        }
      )
    end
  end
end
