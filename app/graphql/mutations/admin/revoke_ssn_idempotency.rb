module Mutations
  module Admin
    class RevokeSsnIdempotency < BaseMutation
      graphql_name 'AdminRevokeSsnIdempotency'

      description 'Allow a restricted/already taken SSN to be used for a new user'

      argument :ssn,
               String,
               required: false,
               description: 'SSN to revoke idempotency for'

      field :ok, Boolean, null: false
      field :errors, [Types::ErrorType], null: true

      def resolve(ssn:)
        unless current_admin
          return(
            OpenStruct.new(
              ok: false,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end

        success = TokenId::Ssn.new(ssn: ssn).revoke_idempotency

        SystemLog.create(
          context: 'info',
          event: 'ssn_released',
          message:
            'Released idempotency restriction due to Profile#ssn_token update',
          data: {
            automatic: false,
            ssn_last_4: ssn.last(4),
            admin_id: current_admin.id
          }
        )

        return OpenStruct.new(ok: success, errors: [])
      rescue TokenId::Ssn::ValidationFailure
        return(
          OpenStruct.new(
            ok: false,
            errors: [
              error_response(
                'ssn',
                'Provided value was not a valid SSN, please try again.'
              )
            ]
          )
        )
      rescue TokenId::Ssn::ApiFailure
        return(
          OpenStruct.new(
            ok: false,
            errors: [
              error_response(
                'ssn',
                'API request to release SSN failed, try again later.'
              )
            ]
          )
        )
      end
    end
  end
end
