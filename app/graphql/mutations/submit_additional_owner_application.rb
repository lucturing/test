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

    def validator_response(validator)
      OpenStruct.new(
        account_application: nil,
        errors:
          validator.errors.map do |e|
            error_response(e.keys.first, e.values.first)
          end
      )
    end

    def resolve(invitation_id:, idempotency_key:)
      return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user',
                                    'Zeta is not opening new accounts at this time. See https://www.askzeta.com for details.')]
          )
        )

      unless current_user
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      # Check current user for fraud issues
      validator = Invitations::FraudValidator.new(user: current_user)
      unless validator.errors.empty?
        log_event(
          name: 'additional-owner-app-submission-fraud-validation-failed',
          source: self.class.name,
          data: validator.errors
        )

        return validator_response(validator)
      end

      # Find invitation
      invitation =
        Invitation.full_claim_eligible.find_by(
          id: invitation_id,
          existing_user_id: current_user.id
        )
      unless invitation && invitation.account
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

      # Validate account for eligibility
      validator = Invitations::AccountValidator.new(account: invitation.account)
      unless validator.errors.empty?
        log_event(
          name: 'additional-owner-app-submission-member-validation-failed',
          source: self.class.name,
          data: validator.errors
        )

        return validator_response(validator)
      end

      # Validate account & household for member limits
      validator =
        Invitations::MemberValidator.new(
          account: invitation.account,
          identity_id: current_user.identity_id
        )
      unless validator.errors.empty?
        log_event(
          name: 'additional-owner-app-submission-member-validation-failed',
          source: self.class.name,
          data: validator.errors
        )

        return validator_response(validator)
      end

      # # Validate idempotency key
      # begin
      #   IdempotencyKey.create(
      #     key: idempotency_key,
      #     location: self.class.name,
      #     user_id: current_user.id
      #   )
      # rescue ActiveRecord::RecordNotUnique
      #   return(
      #     OpenStruct.new(
      #       account_application: nil,
      #       errors: [
      #         error_response(
      #           'idempotency_key',
      #           'Sorry, it looks like this was a duplicate attempt. Please restart your app and try again'
      #         )
      #       ]
      #     )
      #   )
      # end

      creator =
        PersonApplications::Creator.new(
          user: current_user,
          kyc_model: ENV.fetch('JOINT_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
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
                  'Creating your application failed, please contact your Concierge for assistance.'
              }
            ]
          )
        )
      end

      unless invitation.account.team.feature_enabled?(
        TeamFeature::ADDITIONAL_OWNERS
      )
        log_event(
          name: 'additional-owner-personal-app-submission-failed',
          source: self.class.name,
          data: {
            reason: 'feature_not_enabled',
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
                  'This account is not currently eligible for additional owners. Please contact your Concierge for assistance.'
              }
            ]
          )
        )
      end

      submitter =
        AccountApplications::Creators::Additional.new(
          person_application:,
          account: invitation.account
        )

      submitter.process

      if submitter.errors.present?
        log_event(
          name: 'additional-owner-app-submission-failed',
          source: self.class.name,
          data: {
            errors: submitter.errors
          }
        )
        return(
          OpenStruct.new(
            account_application: nil,
            errors: validator_response(submitter)
          )
        )
      end

      account_app = submitter.account_application
      invitation.update(account_application: account_app)

      log_event(
        name: 'additional-owner-app-submitted',
        source: self.class.name,
        data: {
          id: account_app.id,
          invitation_id:
        }
      )

      OpenStruct.new(account_application: account_app, errors: [])
    end
  end
end
