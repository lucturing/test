module Resolvers
  class PaycheckSuggestions < BaseResolver
    argument :team_id, ID, required: false

    type [Types::RecurringDepositSuggestionType], null: true

    def resolve(team_id: nil)
      return [] unless current_user
      team = team_id ? current_user.teams.find_by(id: team_id) : nil

      return [] unless team.present?

      RecurringItemStream
        .paycheck_suggestions
        .where(source: team.accounts.open)
        .not_promoted
        .not_archived
        .active
    end
  end
end
