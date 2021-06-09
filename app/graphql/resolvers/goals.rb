module Resolvers
  class Goals < BaseResolver
    argument :account_ids, [ID], required: false
    type [Types::GoalType], null: true

    argument :include_archived, Boolean, required: false

    def resolve(include_archived: false)
      return ::Goal.none unless current_user
      include_archived ? current_user.goals : current_user.goals.active
    end
  end
end
