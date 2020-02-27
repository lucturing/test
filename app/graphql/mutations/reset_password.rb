module Mutations
  class ResetPassword < BaseMutation
    description 'Allows a user to change their password after getting a reset link'

    argument :password, String, required: true
    argument :token, String, required: true

    field :status, String, null: true
    field :auth_token, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(password:, token:, email:)
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('password', 'cannot be empty')]
      ) unless password.present?
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('token', 'cannot be empty')]
      ) unless token.present?
      return OpenStruct.new(
        status: 'error',
        errors: [error_response('email', 'cannot be empty')]
      ) unless email.present?

      pfm_user = PfmUser.find_by(email: email)

      return OpenStruct.new(
        status: 'error',
        errors: [error_response('token', 'is invalid')]
       ) unless pfm_user && pfm_user.user && pfm_user.user.reset_password_code.to_s == token.to_s

      if pfm_user.update(password: password)
        pfm_user.user.update(reset_password_code: nil)
        UserMailer.profile_changed(user: pfm_user.user, fields: ['password']).deliver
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