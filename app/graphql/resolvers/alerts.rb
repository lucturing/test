module Resolvers
  class Alerts < BaseResolver
    argument :team_id, ID, required: false

    type [Types::AlertType, null: true], null: true

    def resolve(team_id: nil)
      return Alert.none unless current_user
      team = current_user.teams.active.find_by(id: team_id)

      ::AlertsPresenter
        .new(user: current_user, app_version: current_app_version, team: team)
        .present
        .map { |alert| OpenStruct.new(alert) }
    end
  end
end
