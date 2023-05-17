module Resolvers
  class Goals < BaseResolver
    argument :account_ids, [ID], required: false
    argument :filter, Types::Enum::GoalFilterType, required: false
    argument :sorted, Boolean, required: false

    type [Types::GoalType], null: true
    def resolve(filter: 'active', account_ids: nil, sorted: false)
      return ::Goal.none unless current_user
      account_ids_to_query = {
        account_id: account_ids.presence || current_user.account_ids
      }

      goals =
        if sorted
          current_user
            .goals
            .where(account_id: account_ids.presence || current_user.account_ids)
            .left_joins(:subaccount_user_preferences)
            .where(
              subaccount_user_preferences: {
                user_id: [current_user.id, nil]
              }
            )
            .order('subaccount_user_preferences.position asc NULLS LAST')
        else
          current_user.goals.where(account_ids_to_query)
        end

      if filter == 'active'
        goals.active
      elsif filter == 'hard'
        goals.archived
      elsif filter == 'soft'
        goals.soft_archived
      else
        goals
      end
    end
  end
end
