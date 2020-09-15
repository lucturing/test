module Mutations
  class EditPassword < BaseMutation
    description 'Allows a user to change their password'

    argument :password,
             String,
             required: true, description: 'The existing password on the account'
    argument :new_password,
             String,
             required: true, description: 'The new password for the account'
    argument :for_partner,
             Boolean,
             required: false,
             description:
               'If changing the partners password before theyve completed onboarding'

    field :status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(password:, new_password:, for_partner: false)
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

      if for_partner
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
              status: 'error',
              errors: [error_response('user', 'cannot do this')]
            )
          )
        end
      end

      pfm_user =
        for_partner ? current_user.partner.pfm_user : current_user.pfm_user
      unless pfm_user.valid_password?(password)
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'is incorrect')]
          )
        )
      end

      if pfm_user.update(password: new_password)
        unless for_partner || current_user.accounts.empty?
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
