module Resolvers
  class Goals < BaseResolver
    type [Types::GoalType], null: true

    def resolve
      return Goal.none unless current_user
      current_user.goals
    end
  end
end