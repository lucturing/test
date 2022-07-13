module Mutations
  class VerifyTwoFactorCode < BaseMutation
    description 'Validates a two-factor auth code supplied by the user'

    argument :user_id, String, required: true
    argument :code, String, required: true
    argument :duuid, String, required: true
    argument :device_name, String, required: false
    argument :os_platform, String, required: false

    field :token, String, null: true
    field :valid, Boolean, null: false
    field :expired, Boolean, null: false
    field :user, Types::UserType, null: true

    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true
    field :login_locked, Boolean, null: true
    field :remaining_login_attempts, Integer, null: true

    field :errors, [Types::ErrorType], null: true

    def resolve(user_id:, code:, duuid:, device_name: nil, os_platform: nil)
      user = User.find_by(id: user_id)

      if user.blank?
        return(
          OpenStruct.new(
            user: nil,
            valid: false,
            expired: false,
            token: nil,
            login_unlocks_at: nil,
            login_locked: nil,
            remaining_login_attempts: nil,
            errors: [error_response('user', 'could not be found')]
          )
        )
      end

      if user.login_locked?
        return(
          OpenStruct.new(
            user: nil,
            token: nil,
            expired: true,
            valid: false,
            login_unlocks_at: user.login_unlocks_at,
            login_locked: user.login_locked?,
            remaining_login_attempts: 0,
            errors: [error_response('login', 'Has been temporarily disabled')]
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
            errors: [
              error_response(
                'two_factor_code',
                'Whoops, that code is expired. Try again.'
              )
            ]
          )
        )
      end

      if user.valid_two_factor_code?(code)
        user.reset_login_failures
        dr = user.device_registrations.find_or_create_by(duuid: duuid)
        if dr
          device_registration_updates = {}

          device_registration_updates[:platform] =
            os_platform.strip if os_platform.present?

          if device_name.present?
            device_registration_updates[:device_name] = device_name.strip
          end

          if device_registration_updates.keys.size > 0
            dr.update(device_registration_updates)
          end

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
        error =
          if user.login_locked?
            error_response('login', 'Has been temporarily disabled')
          else
            if user.failed_two_factor_code_count > 1
              count = user.remaining_two_factor_verification_attempts
              error_response(
                'two_factor_code',
                "You have #{count} more #{
                  'attempt'.pluralize(count)
                } before the account will be put on a 30 minute pause."
              )
            else
              error_response(
                'two_factor_code',
                "Whoops, that code isn't right. Try again."
              )
            end
          end

        return(
          OpenStruct.new(
            user: nil,
            token: nil,
            expired: false,
            valid: false,
            login_unlocks_at: user.login_unlocks_at,
            login_locked: user.login_locked?,
            remaining_login_attempts: user.remaining_login_attempts,
            errors: [error]
          )
        )
      end
    end
  end
end
