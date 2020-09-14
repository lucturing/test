module Mutations
  class SubmitPersonApplication < BaseMutation
    argument :send_partner, Boolean, required: false
    description 'Creates a person application for the logged in user or their partner'

    field :account_application, Types::AccountApplicationType, null: true
    field :onboarding_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(send_partner: false)
      unless current_user
        return(
          OpenStruct.new(
            account_application: nil,
            onboarding_status: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      target = send_partner ? current_user.partner : current_user

      unless target
        return(
          OpenStruct.new(
            account_application: nil,
            onboarding_status: nil,
            errors: [
              error_response(send_partner ? 'partner' : 'user', 'must exist')
            ]
          )
        )
      end

      unless target.tp_id
        begin
          ::Treasury::PersonApplication.new.create_from_user(user: target)
          target.reload

          # if something goes wrong and the user doesnt get a TP id, return the error
          unless target.tp_id
            target.update(onboarding_status: User::ONBOARDING_STATUSES[:error])
            return(
              OpenStruct.new(
                account_application: nil,
                errors: [{ path: [], message: 'unable to submit application' }],
                onboarding_status: target.onboarding_status
              )
            )
          end
        rescue ::Treasury::Errors::PersonApplicationError => e
          # if something is invalid, return the error from the person application
          return(
            target.update(onboarding_status: User::ONBOARDING_STATUSES[:error])
            OpenStruct.new(
              account_application: nil,
              errors: [{ path: [], message: e.message }],
              onboarding_status: User::ONBOARDING_STATUSES[:error]
            )
          )
        end
      end

      target.update(
        completed_onboarding_at: target.completed_onboarding_at || Time.now.utc,
        onboarding_status: User::ONBOARDING_STATUSES[:pending_partner]
      )
      return(
        OpenStruct.new(
          account_application: nil,
          errors: [],
          onboarding_status: target.onboarding_status
        )
      )
    end
  end
end
