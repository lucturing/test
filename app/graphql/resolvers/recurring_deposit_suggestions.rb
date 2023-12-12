module Resolvers
  class RecurringDepositSuggestions < BaseResolver
    argument :team_id, ID, required: false
    argument :type, String, required: false

    type [Types::RecurringDepositSuggestionType], null: true

    def resolve(team_id: nil, type: 'paycheck')
      return [] unless current_user
      team = team_id ? current_user.teams.find_by(id: team_id) : nil

      return [] unless team.present?

      case type
      when 'all'
        RecurringItemStream
          .paycheck_suggestions
          .where(source: team.accounts.open)
          .not_promoted
          .not_archived
          .active +
          RecurringDeposits::Suggestions.new(account: team.accounts.open.first)
            .list
      when 'paycheck'
        RecurringItemStream
          .paycheck_suggestions
          .where(source: team.accounts.open)
          .not_promoted
          .not_archived
          .active
      when 'recurring_deposit'
        RecurringDeposits::Suggestions.new(account: team.accounts.open.first)
          .list
      else
        []
      end
    end
  end
end
