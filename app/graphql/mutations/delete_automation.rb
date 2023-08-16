module Mutations
  class DeleteAutomation < BaseMutation
    description 'Archives a automation schema'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation you are deleting'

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

      automation = current_user.automations.find_by(id: id)

      unless automation
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      destroyer =
        Automations::Destroyer.new(automation: automation, editor: current_user)

      destroyer.process

      OpenStruct.new(
        ok: destroyer.errors.blank?,
        errors:
          destroyer.errors.map { |e| error_response(e[:field], e[:error]) }
      )
    end
  end
end
