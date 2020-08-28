module Mutations
  class VerifyPasswordReset < BaseMutation
    description 'Verifies the 2FA code sent to a user'
    argument :code, String, required: true

    field :temp_pass, String, null: true
    field :auth_token, String, null: true
    field :user, Types::UserType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(code:)
      user = User.find_by(reset_password_code: code)

      if user
        temp_pass = SecureRandom.hex
        user.pfm_user.update(password: temp_pass)
        OpenStruct.new(
          user: user,
          temp_pass: temp_pass,
          errors: [],
          auth_token: user.pfm_user.auth_token
        )
      else
        OpenStruct.new(
          user: nil,
          temp_pass: nil,
          errors: [error_response('code', 'is not valid')],
          auth_token: nil
        )
      end
    end
  end
end
