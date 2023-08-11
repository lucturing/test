module Households
  class TeamRemover
    attr_reader :team, :errors

    def initialize(team:)
      @household = team.household
      @team = team
      @errors = []
    end

    def process
      return false unless household.is_a?(Household) && team.is_a?(Team)

      if household.subscriptions.active.any?
        household
          .subscriptions
          .active
          .map do |subscription|
            subscription
              .subscription_plan
              .feature_set
              .map do |feature|
                Features::Flipper.new(
                  owner: team,
                  feature: TeamFeature.find_by(name: feature)
                ).disable
              end
          end
      end

      team.update(household: nil)
    end
  end
end
