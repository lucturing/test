# == Schema Information
#
# Table name: households
#
#  id         :bigint           not null, primary key
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Household < ApplicationRecord
  has_many :teams
  has_many :accounts, through: :teams
  has_many :subscriptions, as: :subscriber

  def eligible_subscription_plans
    SubscriptionPlan.active.where(
      code: [
        SubscriptionPlan::TIER_TWO_MONTHLY_KEY,
        SubscriptionPlan::TIER_TWO_YEARLY_KEY
      ]
    )
  end
end
