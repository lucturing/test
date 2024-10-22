module Mutations
  class OpenIndividualAccount < BaseMutation
    description 'Open an individual account & provision team for an existing user'

    argument :idempotency_key,
             ID,
             required: true,
             description: 'Idempotency key'
    argument :team_name, String, required: false,
                                 description: 'The desired team name when the account opens.'
    argument :household_id, ID, required: false,
                                description: 'The household ID to associate with the account.'

    field :errors, [Types::ErrorType], null: true
    field :account_application, Types::AccountApplicationType, null: true

    attr_reader :idempotency_key

    def resolve(idempotency_key:, team_name: nil, household_id: nil)
      unless current_user.present?
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      begin
        IdempotencyKey.create!(key: idempotency_key, user: current_user)
      rescue ActiveRecord::RecordNotUnique
        return respond_with_error('opening is already in progress')
      end

      unless current_user.accounts.individual.count.zero?
        return(
          respond_with_error(
            'could not be opened, as an individual account already exists'
          )
        )
      end

      creator =
        PersonApplications::Creator.new(
          user: current_user,
          kyc_model: ENV.fetch('IND_KYC_MODEL', Alloy::Utils::ZETA_JOURNEY_V1)
        )
      creator.process
      person_application = creator.person_application

      unless person_application.present? &&
             person_application.external_id.present?
        log_error(error_message: 'Person application could be found or created')
        return respond_with_error
      end

      creator =
        AccountApplications::Creators::Standard.new(
          person_applications: [person_application],
          account_type: Account::INDIVIDUAL_TYPE
        )
      creator.process

      account_app = creator.account_application
      account_app.update(new_team_name: team_name,
                         new_household_id: household_id)

      if account_app&.persisted?
        OpenStruct.new(account_application: account_app, errors: [])
      else
        log_error(
          error_message: 'Account application was not created successfully.',
          data: {
            person_application_id: person_application.id
          }
        )
        respond_with_error
      end
    end

    private

    def respond_with_error(
      message = 'could not be opened successfully at this time. Please try again later'
    )
      OpenStruct.new(
        account_application: nil,
        errors: [error_response('account', message)]
      )
    end

    def log_error(error_message:, data: {})
      ErrorLog.create(
        location: "#{self.class}#resolve",
        source: current_user,
        message: error_message,
        data:
      )
    end
  end
end
