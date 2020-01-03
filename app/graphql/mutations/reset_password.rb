module Mutations
  class ResetPassword < BaseMutation
    description 'Allows a user to change their password after getting a reset link'

    argument :password, String, required: true
    argument :token, String, required: true

    field :status, String, null: true
    field :auth_token, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(password:, token:)
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('password', 'cannot be empty')]
      ) unless password.present?
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('token', 'cannot be empty')]
      ) unless token.present?

      pfm_user = PfmUser.find_by(reset_password_token: token)

      return OpenStruct.new(
        status: 'error',
        errors: [error_response('token', 'is invalid')]
       ) unless pfm_user

      if pfm_user.update(password: password, reset_password_token: nil)
        return OpenStruct.new(
          status: 'ok',
          auth_token: pfm_user.auth_token,
          errors: []
        )
      else
        return OpenStruct.new(
          status: 'error',
          errors: model_errors(pfm_user)
        )
      end
    end
  end
end