module Mutations
  class SubmitAccountApplication < BaseMutation
    description 'Creates an account application for the logged in user'

    argument :team_id,
             ID,
             required: false,
             description: '[DEPRECATED] Optional ID of the team to place account in'
    argument :household_id,
             ID,
             required: false,
             description: 'Optional ID of the household to place account in. Defaults to the current user\'s oldest household'
    argument :account_type,
             Types::Enum::AccountTypeType,
             required: false,
             description:
               'The kind of account that should be opened. Defaults to "joint"'

    field :account_application, Types::AccountApplicationType, null: true
    field :onboarding_status, String, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(team_id: nil, household_id: nil,
                account_type: ::Account::JOINT_TYPE)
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

      household = if household_id.present?
                    user.households.find(household_id)
                  elsif team_id.present?
                    team = current_user.teams.find_by(id: team_id)
                    team&.household
                  else
                    current_user.households.with_open_accounts.order(created_at: :asc).first
                  end
      team ||= if team_id.present?
                 current_user.teams.find_by(id: team_id)
               else
                 household&.teams&.order(created_at: :asc)&.first
               end

      # If the user is already part of a household with the max number of accounts, return an error
      if household&.accounts_maxed_out?
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('household',
                                    'Maximum number of accounts reached')],
            onboarding_status: current_user.onboarding_status
          )
        )
      end

      # TODO: Expanded idempotency check ENG-7714
      # If theres already an application inflight, just return it
      if account_app =
           current_user
         .account_applications
         .where(account_type:)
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

      person_applications = []
      users =
        if account_type == Account::JOINT_TYPE
          [current_user, current_user.onboarding_partner]
        else
          [current_user]
        end

      # if this account will push the member count over the limit, return an error
      if household.present?
        net_new_members = users.reject do |u|
          household.includes_member?(user: u)
        end
        if net_new_members.count > household.remaining_member_slots
          return(
            OpenStruct.new(
              account_application: nil,
              errors: [error_response(
                'household',
                'Maximum number of members reached'
              )],
              onboarding_status: current_user.onboarding_status
            )
          )
        end
      end

      kyc_model =
        if account_type == Account::JOINT_TYPE
          ENV.fetch('JOINT_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
        else
          ENV.fetch('SOLO_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
        end
      users.map do |user|
        creator =
          PersonApplications::Creator.new(user:, kyc_model:)
        creator.process
        person_applications << creator.person_application
      end

      # if any person apps dont have a TP id, fail out
      if person_applications.any? { |pa| pa.external_id.nil? }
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

      submitter =
        AccountApplications::Creators::Standard.new(
          person_applications:,
          team_id: team&.id,
          account_type:,
          kyc_model:
        )
      begin
        submitter.process
      rescue ActiveRecord::RecordNotUnique
        return(
          OpenStruct.new(
            account_application: nil,
            onboarding_status: 'error',
            errors: [
              error_response(
                'response',
                'Duplicate account application submitted'
              )
            ]
          )
        )
      end
      account_app = submitter.account_application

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
      if account_app&.persisted? && account_app&.in_progress?
        # we're good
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
      end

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
          errors: [error_response('response', submitter.response)]
        }
      )

      OpenStruct.new(
        account_application: nil,
        onboarding_status: 'error',
        errors: [error_response('response', submitter.response)]
      )
    end
  end
end
