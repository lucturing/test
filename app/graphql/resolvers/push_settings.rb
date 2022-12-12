module Resolvers
  class PushSettings < BaseResolver
    argument :team_id, ID, required: false
    type Types::PushSettingsType, null: true

    def resolve(team_id: nil)
      return nil unless current_user

      if team_id.nil?
        current_user
          .team_memberships
          .joins(:team)
          .merge(Team.active.with_open_accounts)
          .first
      else
        current_user.team_memberships.find_by(team_id: team_id)
      end
    end
  end
end
