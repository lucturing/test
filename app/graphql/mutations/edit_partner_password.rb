module Mutations
  class EditPartnerPassword < BaseMutation
    description 'Allows a user to change their password for inline workflows'

    argument :password,
             String,
             required: true, description: 'The existing password on the account'
    argument :new_password,
             String,
             required: true, description: 'The new password for the account'

    field :status,
          String,
          null: true, description: 'Whether password changing was sucessful'
    field :errors,
          [Types::ErrorType],
          null: true, description: 'Any errors that have occurred'

    def resolve(password:, new_password:)
      unless current_user
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('user', 'must be logged in')]
          )
        )
      end

      unless current_user.partner
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('user', 'must have a partner first')]
          )
        )
      end

      if current_user.partner.tp_id
        return(
          OpenStruct.new(
            status: 'error', errors: [error_response('user', 'cannot do this')]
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

      pfm_user = current_user.partner.pfm_user
      unless pfm_user.valid_password?(password)
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'is incorrect')]
          )
        )
      end

      if pfm_user.update(password: new_password)
        return OpenStruct.new(status: 'ok', errors: [])
      else
        return OpenStruct.new(status: 'error', errors: model_errors(pfm_user))
      end
    end
  end
end
