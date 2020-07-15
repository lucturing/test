module Mutations
  class DeleteGoal < BaseMutation
    description 'Archives a savings goal'

    argument :id,
             ID,
             required: true, description: 'The ID of the goal being edited'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      goal = current_user.goals.find_by(id: id)

      unless goal
        return(
          OpenStruct.new(
            ok: false, errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if Goals::Archiver.new(goal: goal, user: current_user).process
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(
          ok: false, errors: [error_response('id', 'could not be destroyed')]
        )
      end
    end
  end
end
