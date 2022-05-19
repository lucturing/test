module Mutations
  class UnarchiveGoal < BaseMutation
    description 'Undeletes a goal for a user'

    field :errors, [Types::ErrorType], null: true
    field :goal, Types::GoalType, null: true

    argument :id, ID, required: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            goal: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      goal = Goal.where(account: current_user.accounts).find_by(id: id)

      unless goal
        return(
          OpenStruct.new(
            goal: nil,
            errors: [error_response('id', 'does not exist')]
          )
        )
      end

      if goal.update(archiver: nil, archived_at: nil, soft_archived_at: nil)
        OpenStruct.new(goal: goal, errors: [])
      else
        OpenStruct.new(errors: model_errors(goal), goal: nil)
      end
    end
  end
end
