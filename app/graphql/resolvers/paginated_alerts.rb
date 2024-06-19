module Resolvers
  class PaginatedAlerts < BaseResolver
    argument :team_id, ID, required: false
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    type [Types::AlertType, null: true], null: true

    def resolve(page: 1, per_page: 100, team_id: nil)
      return Alert.none unless current_user
      team = current_user.teams.active.find_by(id: team_id)

      presenter =
        ::AlertsPresenter.new(
          user: current_user,
          team: team,
          page: page,
          per_page: per_page
        )
      alerts = presenter.present.map { |alert| OpenStruct.new(alert) }

      OpenStruct.new(
        page: page,
        per_page: per_page,
        alerts: alerts,
        total: presenter.base_alerts.count
      )
    end
  end
end
