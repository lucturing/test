module Resolvers
  class RecurringDepositSuggestions < BaseResolver
    argument :team_id, ID, required: false
    argument :type, String, required: false

    type [Types::RecurringDepositSuggestionType], null: true

    def resolve(team_id: nil, type: 'paycheck')
      return [] unless current_user

      team = team_id ? current_user.teams.find_by(id: team_id) : nil

      return [] unless team.present?

      RecurringDeposits::Suggestions
        .new(account: team.accounts.open.first)
        .list
    end
  end
end
