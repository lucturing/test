module Resolvers
  class Alerts < BaseResolver
    type [Types::AlertType, null: true], null: true

    def resolve
      return Alert.none unless current_user
      ::AlertsPresenter.new(user: current_user).present
    end
  end
end