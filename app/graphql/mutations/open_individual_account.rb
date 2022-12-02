module Mutations
  class OpenIndividualAccount < BaseMutation
    description 'Open an individual account & provision team for an existing user'

    argument :idempotency_key,
             ID,
             required: true,
             description: 'Idempotency key'

    field :errors, [Types::ErrorType], null: true
    field :account_application, Types::AccountApplicationType, null: true

    attr_reader :idempotency_key

    def resolve(idempotency_key:)
      @idempotency_key = idempotency_key

      unless current_user.present?
        return(
          OpenStruct.new(
            account_application: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      if idempotency_error?
        return respond_with_error('opening is already in progress')
      end

      unless current_user.accounts.individual.count.zero?
        return(
          respond_with_error(
            'could not be opened, as an individual account already exists'
          )
        )
      end

      unless account_opener.person_application.present?
        log_error(
          error_message:
            'No existing person application could be found or created'
        )
        return respond_with_error
      end

      account_app = account_opener.process

      if account_app&.persisted?
        OpenStruct.new(account_application: account_app, errors: [])
      else
        log_error(
          error_message: 'Account application was not created successfully.',
          data: {
            person_application_id: account_opener.person_application.id
          }
        )
        respond_with_error
      end
    end

    private

    def idempotency_error?
      IdempotencyKey.create!(key: idempotency_key, user: current_user)
      false
    rescue ActiveRecord::RecordNotUnique
      true
    end

    def account_opener
      @account_opener ||= Users::OpenIndividualAccount.new(user: current_user)
    end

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
        data: data
      )
    end
  end
end
