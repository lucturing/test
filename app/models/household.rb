# == Schema Information
#
# Table name: households
#
#  id         :bigint           not null, primary key
#  name       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
class Household < ApplicationRecord
  DEFAULT_SUBSCRIBED_MAX_MEMBERS = ENV.fetch(
    'DEFAULT_SUBSCRIBED_MAX_MEMBERS',
    5
  ).to_i
  DEFAULT_UNSUBSCRIBED_MAX_MEMBERS = ENV.fetch(
    'DEFAULT_UNSUBSCRIBED_MAX_MEMBERS', 2
  ).to_i
  DEFAULT_UNSUBSCRIBED_MAX_ACCOUNTS = 3
  DEFAULT_SUBSCRIBED_MAX_ACCOUNTS = 5
  LEADS_ID = 8608
  LEADS_MAX = 10

  has_many :teams
  has_many :accounts, through: :teams
  has_many :team_members, through: :teams, source: :members
  has_many :subscriptions, as: :subscriber
  has_many :active_subscriptions,
           -> { active },
           as: :subscriber,
           class_name: Subscription.name
  has_many :active_subscription_plans,
           through: :active_subscriptions,
           source: :subscription_plan
  has_many :household_users
  has_many :members, through: :household_users, source: :user
  has_many :managers,
           -> { where(household_users: { role: HouseholdUser::MANAGER }) },
           through: :household_users,
           source: :user

  scope :with_open_accounts,
        lambda {
          joins(teams: :accounts).merge(Account.open)
        }

  def pending_invitations
    additional_owner_invitations.full_claim_eligible
  end

  def companions
    @companions ||=
      Companion.active.where(account: accounts.open).distinct(:identity_id)
  end

  def additional_owner_invitations
    Invitation.where(account: accounts)
  end

  def global_max_member_limit
    return LEADS_MAX if id == LEADS_ID

    active_subscription_plans.first&.member_limit || DEFAULT_SUBSCRIBED_MAX_MEMBERS
  end

  def globally_maxed_out?
    member_and_invitation_count >= global_max_member_limit
  end

  def members_maxed_out?
    member_and_invitation_count >= max_member_count
  end

  def claimed_members_maxed_out?
    claimed_member_count >= max_member_count
  end

  def accounts_maxed_out?
    accounts.open.count >= max_account_count
  end

  def global_max_account_limit
    return LEADS_MAX if id == LEADS_ID

    active_subscription_plans.first&.account_limit || DEFAULT_SUBSCRIBED_MAX_ACCOUNTS
  end

  def max_member_count
    return LEADS_MAX if id == LEADS_ID

    if active_subscription_plans.count.zero?
      DEFAULT_UNSUBSCRIBED_MAX_MEMBERS
    else
      active_subscription_plans.first.member_limit
    end
  end

  def max_account_count
    return LEADS_MAX if id == LEADS_ID

    if subscriptions.active.count.zero?
      DEFAULT_UNSUBSCRIBED_MAX_ACCOUNTS
    else
      active_subscription_plans.first.account_limit
    end
  end

  def remaining_account_slots
    ct = max_account_count - accounts.open.count
    ct.negative? ? 0 : ct
  end

  # the count of unique identities in the household across owners and companions
  # and outstanding invitations
  def member_and_invitation_count
    claimed_member_count +
      pending_invitations.where(is_new_to_household: true).count
  end

  def claimed_member_count
    unique_identity_ids.count
  end

  def unique_identity_ids
    (members.pluck(:identity_id) + companions.pluck(:identity_id)).uniq
  end

  def remaining_member_slots
    ct = max_member_count - member_and_invitation_count
    ct.negative? ? 0 : ct
  end

  def managed_by?(user:)
    managers.exists?(id: user.id)
  end

  def includes_member?(user:)
    members.exists?(id: user.id)
  end

  def assign_roles_to_team_members
    return if team_member_ids.sort == member_ids.sort

    if managers.empty?
      earliest_team =
        teams.active.with_open_accounts.order(:created_at).first ||
        teams.active.order(:created_at).first
      earliest_team&.members&.each do |member|
        household_users
          .find_or_create_by(user: member)
          .update(role: HouseholdUser::MANAGER)
      rescue StandardError => e
        household_users
          .find_by(user: member)
          .update(role: HouseholdUser::MANAGER)
      end
    end

    teams
      .active
      .with_open_accounts
      .each do |team|
        team.members.each do |member|
          next if household_users.exists?(user: member)

          household_users.create(user: member, role: HouseholdUser::MEMBER)
        end
      end
  end

  # Eligible subscription plans for changing via Jarvis/PlanChanger
  def eligible_admin_subscription_plans
    if subscriptions.resubscription.active.exists?
      return SubscriptionPlan.active.where(
        code: SubscriptionPlan::RESUBSCRIPTION_CODES
      )
    end

    SubscriptionPlan.active.where(
      code: SubscriptionPlan::INITIAL_SUBSCRIPTION_CODES
    )
  end

  # Consumer-facing subscription plans for sub/resubscribing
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

  def instant_subscription_plans
    SubscriptionPlan.active.where(
      code: [
        SubscriptionPlan::TIER_TWO_MONTHLY_INSTANT_KEY,
        SubscriptionPlan::TIER_TWO_YEARLY_INSTANT_KEY
      ]
    )
  end

  def zeta_plus_subscribed?
    subscriptions.active.present?
  end

  def usable_teams(user:)
    teams
      .joins(:team_memberships)
      .where(team_memberships: { user_id: user.id })
      .active
  end
end
