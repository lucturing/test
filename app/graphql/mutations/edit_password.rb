module Mutations
  class EditPassword < BaseMutation
    description 'Allows a user to change their password'

    argument :password,
             String,
             required: true,
             description: 'The existing password on the account'
    argument :new_password,
             String,
             required: true,
             description: 'The new password for the account'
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
        log_event(
          name: 'password-update-failed',
          source: 'Mutations::EditPassword',
          data: {
            errors: [error_response('password', 'cannot be empty')]
          }
        )
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('password', 'cannot be empty')]
          )
        )
      end
      unless new_password.present?
        log_event(
          name: 'password-update-failed',
          source: 'Mutations::EditPassword',
          data: {
            errors: [error_response('new_password', 'cannot be empty')]
          }
        )
        return(
          OpenStruct.new(
            status: 'error',
            errors: [error_response('new_password', 'cannot be empty')]
          )
        )
      end

      # correct User#partner usage
      if for_partner
        unless current_user.onboarding_partner
          log_event(
            name: 'password-update-failed',
            source: 'Mutations::EditPassword',
            data: {
              errors: [error_response('user', 'must have a partner first')]
            }
          )
          return(
            OpenStruct.new(
              status: 'error',
              errors: [error_response('user', 'must have a partner first')]
            )
          )
        end
        if current_user.onboarding_partner.last_person_application_external_id
          log_event(
            name: 'password-update-failed',
            source: 'Mutations::EditPassword',
            data: {
              errors: [error_response('user', 'cannot do this')]
            }
          )
          return(
            OpenStruct.new(
              status: 'error',
              errors: [error_response('user', 'cannot do this')]
            )
          )
        end
      end

      pfm_user =
        if for_partner
          current_user.onboarding_partner.pfm_user
        else
          current_user.pfm_user
        end
      unless pfm_user.valid_password?(password)
        log_event(
          name: 'password-update-failed',
          source: 'Mutations::EditPassword',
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

      if pfm_user.update(password: new_password)
        unless for_partner || current_user.accounts.empty?
          UserMailer.profile_changed(user: current_user, fields: %w[password])
            .deliver
        end
        if for_partner
          current_user.onboarding_partner.update(
            onboarding_status: 'pass-device-post-password'
          )
        end
        log_event(name: 'password-updated', source: 'Mutations::EditPassword')
        return OpenStruct.new(status: 'ok', errors: [])
      else
        log_event(
          name: 'password-update-failed',
          source: 'Mutations::EditPassword',
          data: {
            errors: model_errors(pfm_user)
          }
        )
        return OpenStruct.new(status: 'error', errors: model_errors(pfm_user))
      end
    end
  end
end
