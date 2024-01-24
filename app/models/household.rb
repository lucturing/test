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
  has_many :members, through: :teams
  has_many :subscriptions, as: :subscriber

  def eligible_subscription_plans
    if subscriptions.present?
      SubscriptionPlan.active.where(
        code: [
          SubscriptionPlan::TIER_TWO_MONTHLY_RESUB_KEY,
          SubscriptionPlan::TIER_TWO_YEARLY_RESUB_KEY
        ]
      )
    else
      SubscriptionPlan.active.where(
        code: [
          SubscriptionPlan::TIER_TWO_MONTHLY_KEY,
          SubscriptionPlan::TIER_TWO_YEARLY_KEY
        ]
      )
    end
  end

  def zeta_plus_subscribed?
    subscriptions.active.present?
  end

  def members
    @members ||= User.where(id: teams.map(&:member_ids).flatten.uniq)
  end

  # @anna to do - should expose limited data.
  def managers
    # TODO: https://askzeta.atlassian.net/browse/ENG-5919
    # Create concept of household managers
    members
  end

  # @anna to do - make sure this is all the teams the provided user can access in this household.
  def usable_teams(user:)
    teams.joins(:team_memberships).where(team_memberships: { user_id: user.id })
  end
end
