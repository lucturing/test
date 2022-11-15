module Resolvers
  class Rules < BaseResolver
    argument :account_id, ID, required: false

    type [Types::RuleType], null: true

    def resolve(account_id: nil, team_id: nil)
      return Rule.none unless current_user

      results =
        if team_id.present?
          Rule.for_team(current_user.teams.find_by(id: team_id))
        elsif account_id.present?
          Rule.for_account(current_user.accounts.find_by(id: account_id))
        else
          Rule.for_team(current_user.earliest_active_team)
        end

      results.active
    end
  end
end
