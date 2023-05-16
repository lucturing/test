module Resolvers
  class Paychecks < BaseResolver
    description 'Returns all paychecks for a given team'

    argument :account_ids, [ID], required: true

    type [Types::PaycheckType], null: true

    def resolve(account_ids:)
      unless current_user.present?
        return(
          OpenStruct.new(
            ok: false,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      current_user.paychecks.not_deleted.where(account_id: account_ids)
    end
  end
end
