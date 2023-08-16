module Resolvers
  class Automation < BaseResolver
    description 'Returns an automation'

    argument :id, ID, required: true

    type Types::AutomationType, null: true

    def resolve(id:)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      current_user.automations.find_by(id: id)
    end
  end
end
