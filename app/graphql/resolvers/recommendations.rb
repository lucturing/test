module Resolvers
  class Recommendations < BaseResolver
    argument :team_id, ID, required: true

    type [Types::RecommendationType], null: true

    def resolve(team_id:)
      return nil unless current_user

      team = current_user.teams.find_by(id: team_id)
      return nil unless team

      ::Recommendation.all_for_team(
        team: team,
        user: current_user,
        app_version: current_app_version
      )
    end
  end
end
