module Resolvers
  class Goal < BaseResolver
    argument :id, ID, required: false

    type Types::GoalType, null: true

    def resolve(include_archived: false, id:)
      return nil unless current_user

      current_user.goals.active.find_by(id: id)
    end
  end
end
