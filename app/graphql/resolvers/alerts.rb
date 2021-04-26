module Resolvers
  class Alerts < BaseResolver
    type [Types::AlertType, null: true], null: true

    argument :alert_context, Types::Enum::AlertContextType, required: false

    def resolve(alert_context: nil)
      return Alert.none unless current_user
      ::AlertsPresenter.new(user: current_user, context: alert_context).present
    end
  end
end
