module Mutations
  class SubmitPersonApplication < BaseMutation
    argument :send_partner, Boolean, required: false
    description 'Creates a person application for the logged in user or their partner'

    field :user, Types::UserType, null: true
    field :onboarding_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(send_partner: false)
      unless current_user
        return(
          OpenStruct.new(
            user: nil,
            onboarding_status: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      target = send_partner ? current_user.onboarding_partner : current_user

      unless target
        return(
          OpenStruct.new(
            user: nil,
            onboarding_status: nil,
            errors: [
              error_response(send_partner ? 'partner' : 'user', 'must exist')
            ]
          )
        )
      end

      unless target.person_applications.present?
        begin
          # propagate physical to mailing address
          profile_updater =
            Users::ProfileUpdater.new(
              user: target,
              params: {
                june_2022_attested_at: Time.current
              }
            )
          profile_updater.copy_physical_address_to_mailing

          profile_updater.process

          creator =
            PersonApplications::Creator.new(
              user: target,
              kyc_model: Alloy::Utils::ZETA_MODEL,
              bank_client: Bank.default_bank.bank_client
            )
          creator.process

          # if something goes wrong and the user doesnt get a TP id, return the error
          unless creator.person_application.external_id
            log_event(
              name: 'person-app-submission-failed',
              source: 'Mutations::SubmitPersonApplication',
              data: {
                errors: [
                  error_response('application', 'unable to submit application'),
                  error_response('submitter_errors', creator.errors)
                ]
              }
            )
            target.update(onboarding_status: User::ONBOARDING_STATUSES[:error])
            return(
              OpenStruct.new(
                user: target,
                errors: [{ path: [], message: 'unable to submit application' }],
                onboarding_status: target.onboarding_status
              )
            )
          end
        rescue ::Treasury::Errors::PersonApplicationError => e
          # if something is invalid, return the error from the person application
          log_event(
            name: 'person-app-submission-failed',
            source: 'Mutations::SubmitPersonApplication',
            data: {
              errors: [
                error_response('application', 'unable to submit application')
              ]
            }
          )
          return(
            target.update(onboarding_status: User::ONBOARDING_STATUSES[:error])
            OpenStruct.new(
              user: target,
              errors: [{ path: [], message: e.message }],
              onboarding_status: User::ONBOARDING_STATUSES[:error]
            )
          )
        end
      end

      log_event(
        name: 'person-app-submitted',
        source: 'Mutations::SubmitPersonApplication',
        data: {
          id: target.id
        }
      )

      target.update(
        completed_onboarding_at: target.completed_onboarding_at || Time.current,
        onboarding_status: User::ONBOARDING_STATUSES[:pending_partner]
      )
      return(
        OpenStruct.new(
          user: target,
          errors: [],
          onboarding_status: target.onboarding_status
        )
      )
    end
  end
end
