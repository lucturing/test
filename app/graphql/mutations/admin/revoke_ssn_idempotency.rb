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

        AdminLog.create(
          action: self.class.name,
          params: {
            ssn: ssn.gsub(/.{5}/, '*****')
          },
          admin: current_admin,
          ip_address: context.dig(:log_params, :ip_address),
          browser: context.dig(:log_params, :browser),
          conversation_id: context.dig(:log_params, :conversation_id)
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
