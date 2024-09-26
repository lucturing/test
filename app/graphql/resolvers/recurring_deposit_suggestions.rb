module Resolvers
  class RecurringDepositSuggestions < BaseResolver
    argument :team_id, ID, required: false
    argument :type,
             String,
             required: false,
             description: 'DEPRECATED: This argument is no longer used'

    type [Types::RecurringDepositSuggestionType], null: true

    # Type is always passed as "all" from the client
    def resolve(team_id: nil, type: nil)
      return [] unless current_user

      team = team_id ? current_user.teams.find_by(id: team_id) : nil

      return [] unless team.present?

      RecurringDeposits::Suggestions.new(
        account: team.accounts.open.first,
        include_paycheck_streams: true
      ).list
    end
  end
end
