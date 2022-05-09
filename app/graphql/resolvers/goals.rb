module Resolvers
  class Goals < BaseResolver
    argument :account_ids, [ID], required: false
    argument :filter, Types::Enum::GoalFilterType, required: false

    type [Types::GoalType], null: true
    def resolve(filter: 'active', account_ids: nil)
      return ::Goal.none unless current_user
      account_ids_to_query = {
        account_id: account_ids.presence || current_user.account_ids
      }

      goals = current_user.goals.where(account_ids_to_query)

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
