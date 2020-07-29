module Mutations
  class EditPassword < BaseMutation
    description 'Allows a user to change their password'

    argument :password, String, required: true
    argument :new_password, String, required: true

    field :status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(password:, new_password:)
      unless current_user
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('user', 'must be logged in')]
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

      pfm_user = current_user.pfm_user
      unless pfm_user.valid_password?(password)
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'is incorrect')]
          )
        )
      end

      if pfm_user.update(password: new_password)
        unless current_user.accounts.empty?
          UserMailer.profile_changed(user: current_user, fields: %w[password])
            .deliver
        end
        return OpenStruct.new(status: 'ok', errors: [])
      else
        return OpenStruct.new(status: 'error', errors: model_errors(pfm_user))
      end
    end
  end
end
