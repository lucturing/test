module Households
  class TeamRemover
    attr_reader :team, :household, :errors

    def initialize(team:)
      @household = team.household
      @team = team
      @errors = []
    end

    def account
      @account ||= team.accounts.first
    end

    def process
      return false unless household.is_a?(Household) && team.is_a?(Team)

      handle_subscriptions
      disable_features
      remove_members
      SystemLog.create(
        creator: Admin.system_account,
        context: 'info',
        event: 'team_removed_from_household',
        source: team,
        message: 'Team removed from household',
        data: {
          household_id: household.id,
          member_ids_removed: members_to_remove.pluck(:id)
        }
      )
      team.update(household: nil)
    end

    def remove_members
      household.household_users.where(user: members_to_remove).map(&:destroy)
    end

    def members_to_remove
      return @members_to_remove if @members_to_remove

      other_ids = household.accounts.where.not(id: account.id).map(&:owners).flatten.uniq
      @members_to_remove = account.owners.where.not(id: other_ids)
    end

    def handle_subscriptions
      subscriptions = household
                      .subscriptions
                      .active.where(billing_account: account)

      subscriptions.map do |subscription|
        Subscriptions::Canceler.new(
          subscription:,
          canceler: Admin.system_account,
          code: Subscription::HOUSEHOLD_REMOVAL_CODE
        ).process

        # immediately terminate this team's features
        Subscriptions::ZetaPlusFeatureManager.new(
          subscription:
        ).run(:disable, team)
      end
    end
  end
end
