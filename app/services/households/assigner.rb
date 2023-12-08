module Households
  class Assigner
    attr_reader :team, :household, :create_household_fallback

    def initialize(team:, create_household_fallback: false)
      @team = team
      @create_household_fallback = create_household_fallback
    end

    def process
      return false if team.household
      @household = best_existing_household.presence || Household.create

      if create_household_fallback
        @household = Household.create
      else
        unless household
          ErrorLog.create(
            location: "#{self.class}#process",
            message: 'Household could not be created or assigned',
            data: {
              team_id: team.id
            }
          )
        end
      end
      Households::TeamAdder.new(household: household, team: team).process
    end

    private

    def best_existing_household
      @best_existing_household ||=
        team
          .members
          .map { |member| member.teams.where.not(id: team.id) }
          .flatten
          .compact
          .map(&:household)
          .compact
          .first
    end
  end
end
