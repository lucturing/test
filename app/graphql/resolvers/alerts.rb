module Resolvers
  class Alerts < BaseResolver
    type [Types::AlertType, null: true], null: true

    def resolve
      return Alert.none unless current_user

      ::AlertsPresenter.new(
        user: current_user, app_version: current_app_version
      ).present
    end
  end
end
