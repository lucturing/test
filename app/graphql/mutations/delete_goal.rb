module Mutations
  class DeleteGoal < BaseMutation
    description 'Archives a savings goal'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the goal being edited'

    argument :archive_type,
             String,
             required: false,
             description: 'The type of archive, e.g. hard or soft'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, archive_type: 'hard')
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      goal = current_user.goals.find_by(id: id)

      unless goal
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if Goals::Archiver.new(
           goal: goal,
           user: current_user,
           archive_type: archive_type
         ).process
        OpenStruct.new(ok: true, errors: [])
      else
        OpenStruct.new(
          ok: false,
          errors: [error_response('id', 'could not be destroyed')]
        )
      end
    end
  end
end
