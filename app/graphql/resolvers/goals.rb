module Resolvers
  class Goals < BaseResolver
    argument :account_ids, [ID], required: false
    type [Types::GoalType], null: true

    argument :include_archived, Boolean, required: false

    def resolve(include_archived: false, account_ids: nil)
      return ::Goal.none unless current_user
      account_ids_to_query = {
        account_id: account_ids.presence || current_user.account_ids
      }

      if include_archived
        current_user.goals.where(account_ids_to_query)
      else
        current_user.goals.where(account_ids_to_query).active
      end
    end
  end
end
