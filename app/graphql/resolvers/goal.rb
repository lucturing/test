module Resolvers
  class Goal < BaseResolver
    argument :include_archived, Boolean, required: false
    argument :id, ID, required: false

    type Types::GoalType, null: true

    def resolve(include_archived: false, id:)
      return Goal.none unless current_user

      if include_archived
        current_user.goals
      else
        current_user.goals.active.find_by(id: id)
      end
    end
  end
end
