# == Schema Information
#
# Table name: engagement_profiles
#
#  id                           :bigint           not null, primary key
#  card_decline_percent         :integer          default(0)
#  current_bill_reserve_balance :integer          default(0)
#  dd_tx_30_day_count           :integer          default(0)
#  first_vip_interest_paid_at   :datetime
#  monthly_avg_card_spend       :integer          default(0)
#  monthly_avg_tx_count         :float            default(0.0)
#  sent_wire_count              :integer          default(0)
#  source_type                  :string
#  spend_from_tx_count          :integer          default(0)
#  support_comment_30_day_count :integer          default(0)
#  total_goal_balance           :integer          default(0)
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  source_id                    :bigint
#
# Indexes
#
#  index_engagement_profiles_on_source  (source_type,source_id)
#
class EngagementProfile < ApplicationRecord
  DD_THRESHOLD_COUNT = 2
  TAGGED_THRESHOLD_COUNT = 10
  SUPPORT_COMMENT_THRESHOLD_COUNT = 10
  DECLINE_THRESHOLD_PERCENT = 2

  belongs_to :source, polymorphic: true

  def likely_happy_camper?
    return false if high_percentage_of_declines? || highly_engaged_with_support?

    !!(
      frequent_spender? || big_spender? || habitual_direct_depositor? ||
        sent_wire? || utilizes_tags_frequently? || reserves_for_bills? ||
        saves_for_goals?
    )
  end

  def high_percentage_of_declines?
    card_decline_percent >= DECLINE_THRESHOLD_PERCENT
  end

  def highly_engaged_with_support?
    support_comment_30_day_count >= SUPPORT_COMMENT_THRESHOLD_COUNT
  end

  def habitual_direct_depositor?
    dd_tx_30_day_count >= DD_THRESHOLD_COUNT
  end

  def sent_wire?
    sent_wire_count > 0
  end

  def utilizes_tags_frequently?
    spend_from_tx_count > TAGGED_THRESHOLD_COUNT
  end

  def reserves_for_bills?
    return false if bank_profile.blank?
    current_bill_reserve_balance >= bank_profile.current_bill_reserve_balance
  end

  def saves_for_goals?
    return false if bank_profile.blank?
    total_goal_balance >= bank_profile.total_goal_balance
  end

  def frequent_spender?
    return false if bank_profile.blank?
    monthly_avg_tx_count >= bank_profile.monthly_avg_tx_count
  end

  def big_spender?
    return false if bank_profile.blank?
    monthly_avg_card_spend >= bank_profile.monthly_avg_card_spend
  end

  def bank_profile
    Bank.default_bank&.engagement_profile
  end
end
