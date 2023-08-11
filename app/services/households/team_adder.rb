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
                ).enable
              end
          end
      end
    end
  end
end
