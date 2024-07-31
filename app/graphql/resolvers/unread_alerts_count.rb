module Resolvers
  class UnreadAlertsCount < BaseResolver
    argument :team_id, ID, required: false

    type Int, null: true

    def resolve(team_id: nil)
      return Alert.none unless current_user

      presenter =
        ::AlertsPresenter.new(
          user: current_user,
          team: team_id ? current_user.teams.active.find_by(id: team_id) : nil
        )

      presenter.scoped_alerts.where(read_at: nil).count
    end
  end
end
