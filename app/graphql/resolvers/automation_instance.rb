module Resolvers
  class AutomationInstance < BaseResolver
    description 'Returns an automation instance'

    argument :id, ID, required: true

    type Types::AutomationInstanceType, null: true

    def resolve(id:)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      ::AutomationInstance
        .where(automation_id: current_user.automations.pluck(:id))
        .find_by(id: id)
    end
  end
end
