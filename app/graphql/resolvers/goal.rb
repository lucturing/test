module Resolvers
  class Goal < BaseResolver
    argument :id, ID, required: false

    type Types::GoalType, null: true

    def resolve(id:)
      return nil unless current_user

      current_user.goals.find_by(id: id)
    end
  end
end
