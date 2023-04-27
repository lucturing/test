module Mutations
  class ResetForgotPassword < BaseMutation
    description 'Allows a user to change their password'
    argument :email, String, required: true, description: 'Email of the account'
    argument :password,
             String,
             required: true,
             description: 'The existing password on the account'
    argument :new_password,
             String,
             required: true,
             description: 'The new password for the account'

    field :status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(email:, password:, new_password:)
      unless email.present?
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'cannot be empty')]
          )
        )
      end
      unless password.present?
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'cannot be empty')]
          )
        )
      end
      unless new_password.present?
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('new_password', 'cannot be empty')]
          )
        )
      end

      user = User.find_by(email: email)
      unless user
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'is incorrect')]
          )
        )
      end

      unless user.valid_password?(password)
        log_event(
          name: 'forgot-password-failed',
          source: 'Mutations::ResetForgotPassword',
          data: {
            errors: [error_response('password', 'is incorrect')]
          }
        )
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'is incorrect')]
          )
        )
      end

      if user.update_password(new_password)
        log_event(
          name: 'forgot-password-updated',
          source: 'Mutations::ResetForgotPassword'
        )
        user.reset_login_failures
        return OpenStruct.new(status: 'ok', errors: [])
      else
        log_event(
          name: 'forgot-password-failed',
          source: 'Mutations::ResetForgotPassword'
        )
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'could not be updated')]
          )
        )
      end
    end
  end
end
