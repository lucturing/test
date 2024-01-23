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
    members
  end

  # @anna to do - make sure this is all the teams the provided user can access in this household.
  def usable_teams(user:)
    teams.joins(:team_memberships).where(team_memberships: { user_id: user.id })
  end

  # @anna to do - this should provide limited data to the gql type for the teams tehy can see information about.
  def all_teams
    teams.map do |t|
      OpenStruct.new(
        id: t.id,
        avatar: t.avatar,
        is_vip: t.accounts.vip.exists?,
        name: t.name,
        members:
          t.members.map do |u|
            OpenStruct.new(
              id: u.id,
              first_name: u.first_name,
              last_name: u.last_name,
              profile: OpenStruct.new(avatar: u.profile.avatar)
            )
          end
      )
    end
  end
end
