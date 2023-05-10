module Mutations
  class DeletePaycheck < BaseMutation
    description 'Archives a paycheck schema'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the paycheck you are deleting'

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

      paycheck = current_user.paychecks.find_by(id: id)

      unless paycheck
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      destroyer =
        Paychecks::Destroyer.new(paycheck: paycheck, editor: current_user)

      destroyer.process

      OpenStruct.new(
        ok: destroyer.errors.blank?,
        errors:
          destroyer.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
