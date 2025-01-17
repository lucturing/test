module Resolvers
  class RecurringDepositSuggestions < BaseResolver
    argument :team_id, ID, required: false
    argument :type,
             String,
             required: false,
             description: 'DEPRECATED: This argument is no longer used'
    argument :subaccount_id,
             ID,
             required: false,
             description: 'Subaccount ID to retrieve suggestions for. If provided, team_id is ignored.'

    type [Types::RecurringDepositSuggestionType], null: true

    # Type is always passed as "all" from the client
    def resolve(team_id: nil, type: nil, subaccount_id: nil)
      return [] unless current_user

      if subaccount_id.present?
        subaccount = current_user.subaccounts.find_by(id: subaccount_id)
        return [] unless subaccount.present?

        RecurringDeposits::Suggestions.new(
          account: subaccount.account,
          include_paycheck_streams: true
        ).list + Subaccounts::AutomationSuggestions.new(subaccount:).list
      elsif team_id.present?
        team = team_id ? current_user.teams.find_by(id: team_id) : nil

        return [] unless team.present?

        RecurringDeposits::Suggestions.new(
          account: team.accounts.open.first,
          include_paycheck_streams: true
        ).list

      else
        []
      end
    end
  end
end
