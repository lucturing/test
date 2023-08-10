module Backfills
  class AssignTeamToHouseholdJob < ActiveJob::Base
    queue_as :low

    def perform(team_id: nil)
      if team_id
        team = Team.find(team_id)
        return unless team.accounts.present?
        team.update(household_id: team.accounts.first.deprecated_household_id)
      else
        Team
          .where(household_id: nil)
          .pluck(:id)
          .map { |id| AssignTeamToHouseholdJob.perform_later(team_id: id) }
      end
    end
  end
end
