module Mutations
  class VerifyTwoFactorCode < BaseMutation
    description 'Validates a two-factor auth code supplied by the user'

    argument :code, String, required: true
    argument :duuid, String, required: true

    field :errors, [Types::ErrorType], null: true
    field :valid, Boolean, null: false
    field :expired, Boolean, null: false

    def resolve(code:, duuid:)
      if current_user.blank?
        return(
          OpenStruct.new(
            valid: false,
            expired: false,
            errors: [error_response('user', 'must be logged in')]
          )
        )
      end

      if current_user.two_factor_code_expired?
        return(
          OpenStruct.new(
            expired: true,
            valid: false,
            errors: [error_response('two_factor_code', 'Is expired.')]
          )
        )
      end

      if current_user.valid_two_factor_code?(code)
        if current_user.device_registrations.create(duuid: duuid)
          return OpenStruct.new(expired: false, valid: true, errors: [])
        else
          return(
            OpenStruct.new(
              expired: false,
              valid: true,
              errors: [error_response('device', 'Could not be registered.')]
            )
          )
        end
      else
        return(
          OpenStruct.new(
            expired: false,
            valid: false,
            errors: [error_response('two_factor_code', 'Is not valid.')]
          )
        )
      end
    end
  end
end
