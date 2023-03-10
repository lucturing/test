module Mutations
  class SubmitAccountApplication < BaseMutation
    description 'Creates an account application for the logged in user'

    argument :team_id,
             ID,
             required: false,
             description: 'Optional ID of the team to place account in'
    argument :account_type,
             Types::Enum::AccountTypeType,
             required: false,
             description:
               'The kind of account that should be opened. Defaults to "joint"'

    field :account_application, Types::AccountApplicationType, null: true
    field :onboarding_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(team_id: nil, account_type: ::Account::JOINT_TYPE)
      unless current_user
        return(
          OpenStruct.new(
            account_application: nil,
            onboarding_status: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless current_user.can_apply_for_account?
        log_event(
          name: 'account-app-submission-failed',
          source: 'Mutations::SubmitAccountApplication',
          data: {
            errors: [
              error_response(
                'user',
                'unable to submit application - user has previously been denied KYC'
              )
            ]
          }
        )

        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'unable to submit application')],
            onboarding_status: current_user.onboarding_status
          )
        )
      end

      # If theres already an application inflight, just return it
      if account_app =
           current_user
             .account_applications
             .where(account_type: account_type)
             .not_archived
             .last
        log_event(
          name: 'account-app-submission-processing',
          source: 'Mutations::SubmitAccountApplication',
          data: {
            id: account_app.id,
            errors: [
              error_response('application', 'is already being submitted')
            ]
          }
        )
        return(
          OpenStruct.new(
            account_application: account_app,
            errors: [],
            onboarding_status: current_user.onboarding_status
          )
        )
      end

      current_latest_pa = current_user.last_person_application&.external_id
      partner_latest_pa =
        current_user.onboarding_partner&.last_person_application&.external_id

      missing_person_app =
        if account_type == Account::JOINT_TYPE
          current_latest_pa.blank? || partner_latest_pa.blank?
        else
          current_latest_pa.blank?
        end

      # if the user doesnt have a TP id, fail out
      if missing_person_app
        log_event(
          name: 'account-app-submission-failed',
          source: 'Mutations::SubmitAccountApplication',
          data: {
            errors: [
              error_response('user', 'must have a person application first')
            ]
          }
        )
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [
              {
                path: [],
                message:
                  'unable to submit application - person application must be submitted first'
              }
            ],
            onboarding_status: current_user.onboarding_status
          )
        )
      end

      if account_type == ::Account::INDIVIDUAL_TYPE
        user = current_user
        partner = nil
      elsif current_user.created_at < current_user.onboarding_partner.created_at
        user = current_user
        partner = current_user.onboarding_partner
      else
        user = current_user.onboarding_partner
        partner = current_user
      end
      submitter =
        case account_type
        when ::Account::JOINT_TYPE
          AccountApplications::Submitter.new(
            user_application: user.last_person_application,
            partner_application: partner.last_person_application,
            team_id: team_id
          )
        when ::Account::INDIVIDUAL_TYPE
          Users::OpenIndividualAccount.new(user: current_user)
        else
          nil
        end

      submitter.process
      account_app = submitter.account_application

      if account_app&.persisted? && account_app&.tp_id.present?
        log_event(
          name: 'account-app-submitted',
          source: 'Mutations::SubmitAccountApplication',
          data: {
            id: account_app.id
          }
        )
        user.update(
          completed_onboarding_at: Time.current,
          onboarding_status: User::ONBOARDING_STATUSES[:completed]
        )
        partner&.update(
          completed_onboarding_at:
            current_user.onboarding_partner.completed_onboarding_at ||
              Time.current,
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
        user.update(
          completed_onboarding_at: Time.current,
          onboarding_status: 'error'
        )
        partner&.update(
          completed_onboarding_at:
            current_user.onboarding_partner.completed_onboarding_at ||
              Time.current,
          onboarding_status: 'error'
        )
        log_event(
          name: 'account-app-submission-failed',
          source: 'Mutations::SubmitAccountApplication',
          data: {
            errors: [error_response('response', account_app.response)]
          }
        )
        return(
          OpenStruct.new(
            account_application: nil,
            onboarding_status: 'error',
            errors: [error_response('response', account_app.response)]
          )
        )
      end
    end
  end
end
