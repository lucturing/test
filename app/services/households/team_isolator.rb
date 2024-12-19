module Households
  class TeamIsolator
    attr_reader :team, :household, :errors

    def initialize(team:)
      @team = team
      @errors = []
    end

    def process
      return false unless team.is_a?(Team)

      unless TeamRemover.new(team:).process

        @errors << { remover: 'Removal encountered an error' }
      end

      @household = Household.create(name: 'New Household')

      TeamAdder.new(team:, household:).process
    end
  end
end
