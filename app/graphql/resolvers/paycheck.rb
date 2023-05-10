module Resolvers
  class Paycheck < BaseResolver
    description 'Returns a paycheck'

    argument :id, ID, required: true

    type Types::PaycheckType, null: true

    def resolve(id:)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      current_user.paychecks.find_by(id: id)
    end
  end
end
