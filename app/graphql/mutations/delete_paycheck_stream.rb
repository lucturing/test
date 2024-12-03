module Mutations
  class DeletePaycheckStream < BaseMutation
    description 'Archives a Paycheck Stream'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the Paycheck Stream you are deleting'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      unless current_user
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      stream = current_user.paycheck_streams.find_by(id:)

      unless stream.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      if stream.archived?
        OpenStruct.new(
          ok: true,
          errors: []
        )
      else
        stream.archive!(archiver: current_user)
        OpenStruct.new(
          ok: true,
          errors: []
        )
      end
    end
  end
end
