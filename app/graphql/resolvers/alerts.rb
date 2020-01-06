module Resolvers
  class Alerts < BaseResolver
    type [Types::AlertType, null: true], null: true

    def resolve
      return Alert.none unless current_user
      current_user.alerts
    end
  end
end