module Resolvers
  class PaydayInstance < BaseResolver
    description 'Returns a paycheck'

    argument :id, ID, required: true

    type Types::PaydayInstanceType, null: true

    def resolve(id:)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      ::PaydayInstance
        .where(paycheck_id: current_user.paychecks.pluck(:id))
        .find_by(id: id)
    end
  end
end
