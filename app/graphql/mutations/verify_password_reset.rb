module Mutations
  class VerifyPasswordReset < BaseMutation
    description 'Verifies the 2FA code sent to a user'

    argument :code, String, required: true
    argument :email, String, required: false

    field :temp_pass, String, null: true
    field :auth_token, String, null: true
    field :user, Types::UserType, null: true
    field :email, String, null: true

    field :login_unlocks_at, GraphQL::Types::ISO8601DateTime, null: true
    field :login_locked, Boolean, null: true
    field :remaining_login_attempts, Integer, null: true

    field :errors, [Types::ErrorType], null: true

    def resolve(code:, email: nil)
      return invalid_response unless code.present?

      # get rid of this fuzzy lookup after 6.8 is in the wild long enough
      if email
        user = User.find_by(email: email)
        if user&.reset_password_code.to_s != code.to_s
          ErrorLog.create(
            message: 'verify-password-reset-failed',
            data: {
              email: email,
              expected: user&.reset_password_code,
              provided: code
            },
            no_notify: true
          )
          return invalid_response
        end
      else
        user = User.find_by(reset_password_code: code)
        return invalid_response unless user
      end

      temp_pass = SecureRandom.hex
      user.update_password(temp_pass)
      user.update(reset_password_code: nil)
      OpenStruct.new(
        user: user,
        email: user.email,
        temp_pass: temp_pass,
        login_unlocks_at: user&.login_unlocks_at,
        login_locked: user&.login_locked?,
        remaining_login_attempts: user&.remaining_login_attempts,
        errors: [],
        auth_token: user.auth_token
      )
    end

    def invalid_response
      OpenStruct.new(
        user: nil,
        email: nil,
        temp_pass: nil,
        login_unlocks_at: nil,
        login_locked: nil,
        remaining_login_attempts: nil,
        errors: [error_response('code', 'is not valid')],
        auth_token: nil
      )
    end
  end
end
