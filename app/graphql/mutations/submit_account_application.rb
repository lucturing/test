module Mutations
  class SubmitAccountApplication < BaseMutation
    description 'Creates an account application for the logged in user'

    field :account_application, Types::AccountApplicationType, null: true
    field :onboarding_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve
      unless current_user
        return(
          OpenStruct.new(
            account_application: nil,
            onboarding_status: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      # If theres already an application inflight, just return it
      if account_app = current_user.account_applications.last
        return(
          OpenStruct.new(
            account_application: account_app,
            errors: [],
            onboarding_status: current_user.onboarding_status
          )
        )
      end

      # if the user doesnt have a TP id, register them
      unless current_user.tp_id
        begin
          ::Treasury::PersonApplication.new.create_from_user(user: current_user)
          current_user.reload

          # if something goes wrong and the user doesnt get a TP id, return the error
          unless current_user.tp_id
            current_user.update(
              onboarding_status: User::ONBOARDING_STATUSES[:error]
            )
            return(
              OpenStruct.new(
                account_application: nil,
                errors: [{ path: [], message: 'unable to submit application' }],
                onboarding_status: current_user.onboarding_status
              )
            )
          end
        rescue ::Treasury::Errors::PersonApplicationError => e
          # if something is invalid, return the error from the person application
          return(
            current_user.update(
              onboarding_status: User::ONBOARDING_STATUSES[:error]
            )
            OpenStruct.new(
              account_application: nil,
              errors: [{ path: [], message: e.message }],
              onboarding_status: User::ONBOARDING_STATUSES[:error]
            )
          )
        end
      end

      # If the user doesnt have a partner yet, we need to wait for them to onboard
      if current_user.partner.nil?
        current_user.invitations.unclaimed.map(&:handle_delivery)
        current_user.update(
          completed_onboarding_at:
            current_user.completed_onboarding_at || Time.now.utc,
          onboarding_status: User::ONBOARDING_STATUSES[:pending_partner]
        )
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [],
            onboarding_status: current_user.onboarding_status
          )
        )
      end

      # if the partner is present and has a TP id, they were here first, so let's submit the app!
      if current_user.partner.tp_id.present?
        if current_user.created_at < current_user.partner.created_at
          user = current_user
          partner = current_user.partner
        else
          user = current_user.partner
          partner = current_user
        end
        account_app = Treasury::Apply.new(user: user, partner: partner).submit

        if account_app.persisted?
          # record onboarding timestamp and status
          current_user.update(
            completed_onboarding_at: Time.now.utc,
            onboarding_status: User::ONBOARDING_STATUSES[:completed]
          )
          current_user.partner.update(
            completed_onboarding_at:
              current_user.partner.completed_onboarding_at || Time.now.utc,
            onboarding_status: User::ONBOARDING_STATUSES[:completed]
          )
          return(
            OpenStruct.new(
              account_application: account_app,
              errors: [],
              onboarding_status: current_user.onboarding_status
            )
          )
        else
          # the application didnt save
          current_user.update(
            completed_onboarding_at: Time.now.utc, onboarding_status: 'error'
          )
          current_user.partner.update(
            completed_onboarding_at:
              current_user.partner.completed_onboarding_at || Time.now.utc,
            onboarding_status: 'error'
          )
          return(
            OpenStruct.new(
              account_application: nil,
              onboarding_status: 'error',
              errors: [error_response('response', account_app.response)]
            )
          )
        end
      else
        # the partner started onboarding, but hasnt finished
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [],
            onboarding_status: current_user.onboarding_status
          )
        )
      end
    end
  end
end
