module Resolvers
  class PaginatedAlerts < BaseResolver
    argument :team_id, ID, required: false
    argument :page, Integer, required: false
    argument :per_page, Integer, required: false

    type Types::AlertsPaginationType, null: true

    def resolve(page: 1, per_page: 100, team_id: nil)
      unless current_user
        return OpenStruct.new(
          page:,
          per_page:,
          alerts: Alerts.none,
          total: 0
        )
      end
      team = current_user.teams.active.find_by(id: team_id)

      presenter =
        ::AlertsPresenter.new(
          user: current_user,
          team:,
          page:,
          per_page:
        )
      alerts = presenter.present.map { |alert| OpenStruct.new(alert) }

      OpenStruct.new(
        page:,
        per_page:,
        alerts:,
        total: presenter.base_alerts.count
      )
    end
  end
end
