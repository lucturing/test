module Mutations
  class SubmitAdditionalOwnerApplication < BaseMutation
    description 'Creates an additional owner application for the logged in user'

    argument :invitation_id,
             ID,
             required: false,
             description:
               'The ID of the invitation that instructs what account to add to'

    argument :idempotency_key,
             String,
             required: true,
             description: 'An idempotency key to prevent duplicate submissions'

    field :account_application, Types::AccountApplicationType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(invitation_id:, idempotency_key:)
      unless current_user
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless Invitations::FraudValidator.new(user: current_user).errors.empty?
        log_event(
          name: 'additional-owner-app-submission-fraud-failed',
          source: self.class.name
        )

        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'unable to submit application')]
          )
        )
      end

      invitation =
        Invitation.full_claim_eligible.find_by(
          id: invitation_id,
          claimed_user_id: current_user.id
        )
      unless invitation
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [
              error_response(
                'invitation_id',
                "That invitation either doesn't exist or isn't for you"
              )
            ]
          )
        )
      end

      begin
        IdempotencyKey.create(
          key: idempotency_key,
          location: self.class.name,
          user_id: current_user.id
        )
      rescue ActiveRecord::RecordNotUnique
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [
              error_response(
                'idempotency_key',
                'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
              )
            ]
          )
        )
      end

      creator =
        PersonApplications::Creator.new(
          user: user,
          kyc_model: ENV.fetch('JOINT_KYC_MODEL', Alloy::Utils::ZETA_MODEL)
        )
      creator.process

      person_application = creator.person_application

      # if any person apps dont have a TP id, fail out
      if person_application.external_id.nil?
        log_event(
          name: 'additional-owner-persona-app-submission-failed',
          source: self.class.name,
          data: {
            errors: creator.errors,
            person_application_id: person_application&.id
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
            ]
          )
        )
      end

      submitter =
        AccountApplications::Creators::Additional.new(
          person_application: person_application,
          team_id: team_id,
          account_type: account_type,
          kyc_model: kyc_model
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

      if account_app&.persisted? && account_app.in_progress?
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
      return(
        OpenStruct.new(
          account_application: nil,
          onboarding_status: 'error',
          errors: [error_response('response', submitter.response)]
        )
      )
    end
  end
end
