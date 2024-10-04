module Households
  class Assigner
    attr_reader :team, :household, :create_household_fallback, :new_household_id

    def initialize(team:, create_household_fallback: false,
                   new_household_id: nil)
      @team = team
      @create_household_fallback = create_household_fallback
      @new_household_id = new_household_id
    end

    def process
      return false if team.household

      @household =
        best_existing_household.presence || Household.create(name: team.name)

      unless household
        ErrorLog.create(
          location: "#{self.class}#process",
          message: 'Household could not be created or assigned',
          data: {
            team_id: team.id
          }
        )
      end

      Households::TeamAdder.new(household:, team:).process
    end

    private

    def best_existing_household
      # find earliest active household any team member user is a member of
      @best_existing_household ||= if new_household_id
                                     eligible_households.find_by(id: new_household_id) || eligible_households.first
                                   else
                                     eligible_households.first
                                   end
    end

    def eligible_households
      Household
        .joins(:members)
        .where(members: { id: team.members.pluck(:id) }).order(:created_at)
    end
  end
end
