module Households
  class TeamAdder
    attr_reader :household, :team, :errors

    def initialize(household:, team:)
      @household = household
      @team = team
      @errors = []
    end

    def process
      return false unless household.is_a?(Household) && team.is_a?(Team)

      team.update(household: household)
      if household.name.blank?
        household.update(
          name:
            household
              .reload
              .teams
              .active
              .with_open_accounts
              .order(:created_at)
              .first
              &.name || team.name
        )
      end
      household.reload.assign_roles_to_team_members

      if household.subscriptions.active.any?
        household
          .subscriptions
          .active
          .map do |subscription|
            Subscriptions::ZetaPlusFeatureManager.new(
              subscription: subscription
            ).enable
          end
      end
    end
  end
end
