module Mutations
  class VerifyTwoFactorCode < BaseMutation
    description 'Validates a two-factor auth code supplied by the user'

    argument :user_id, String, required: true
    argument :code, String, required: true
    argument :duuid, String, required: true

    field :token, String, null: true
    field :valid, Boolean, null: false
    field :expired, Boolean, null: false
    field :user, Types::UserType, null: true

    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true
    field :login_locked, Boolean, null: true
    field :remaining_login_attempts, Integer, null: true

    field :errors, [Types::ErrorType], null: true

    def resolve(user_id:, code:, duuid:)
      user = User.find_by(id: user_id)

      if user.blank?
        return(
          OpenStruct.new(
            user: nil,
            valid: false,
            expired: false,
            login_unlocks_at: nil,
            login_locked: nil,
            remaining_login_attempts: nil,
            errors: [error_response('user', 'could not be found')]
          )
        )
      end

      if user.two_factor_code_expired?
        return(
          OpenStruct.new(
            user: nil,
            token: nil,
            expired: true,
            valid: false,
            login_unlocks_at: user.login_unlocks_at,
            login_locked: user.login_locked?,
            remaining_login_attempts: user.remaining_login_attempts,
            errors: [error_response('two_factor_code', 'Is expired.')]
          )
        )
      end

      if user.valid_two_factor_code?(code)
        if user.device_registrations.create(duuid: duuid)
          return(
            OpenStruct.new(
              user: user,
              token: user.pfm_user.auth_token,
              expired: false,
              valid: true,
              login_unlocks_at: user.login_unlocks_at,
              login_locked: user.login_locked?,
              remaining_login_attempts: user.remaining_login_attempts,
              errors: []
            )
          )
        else
          return(
            OpenStruct.new(
              user: nil,
              token: nil,
              expired: false,
              valid: true,
              login_unlocks_at: user.login_unlocks_at,
              login_locked: user.login_locked?,
              remaining_login_attempts: user.remaining_login_attempts,
              errors: [error_response('device', 'Could not be registered.')]
            )
          )
        end
      else
        return(
          OpenStruct.new(
            user: nil,
            token: nil,
            expired: false,
            valid: false,
            login_unlocks_at: user.login_unlocks_at,
            login_locked: user.login_locked?,
            remaining_login_attempts: user.remaining_login_attempts,
            errors: [error_response('two_factor_code', 'Is not valid.')]
          )
        )
      end
    end
  end
end
