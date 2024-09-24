# DEPRECATED: This resolver is no longer used, but is still
# around for backwards compatibility with app versions before 5.9.0
module Resolvers
  class PaycheckSuggestions < BaseResolver
    argument :team_id, ID, required: false

    type [Types::RecurringDepositSuggestionType], null: true

    def resolve(team_id: nil)
      []
    end
  end
end
