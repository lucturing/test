module AccountApplications
  module Creators
    class Companion
      attr_reader :account_application,
                  :errors,
                  :response,
                  :person_application,
                  :account,
                  :async_submit

      def initialize(person_application:, account:, async_submit: true)
        @person_application = person_application
        @account = account
        @async_submit = async_submit
        @errors = []
      end

      def account_application
        return @account_application if @account_application

        @account_application =
          AccountApplication.new(
            result_account: account,
            status: 'pending',
            product: account.account_application.product,
            bank_client: account.account_application.bank_client,
            skip_notifications: false,
            account_type: account.account_application.account_type,
            application_type: AccountApplication::COMPANION_KEY,
            kyc_model: person_application.kyc_model,
            idempotency_key:
              "companion-application-#{account.id}-#{person_application.user_id}",
            team_id: account.account_application.account.team.id
          )

        @account_application
      end

      def process
        validate
        return nil if errors.present?

        begin
          account_application.save
        rescue ActiveRecord::RecordNotUnique => e
          errors << {
            account_application:
              "could not be saved: #{
                account_application.errors.full_messages.join(', ')
              }"
          }
          return nil
        end

        unless account_application.persisted?
          errors << {
            account_application:
              "could not be saved: #{
                account_application.errors.full_messages.join(', ')
              }"
          }

          ErrorLog.create(
            source: account_application,
            data: {
              person_application_id: person_application.id
            },
            location: "#{self.class.name}#process",
            message: 'additional_application_creation_failed'
          )
          return nil
        end

        account_application.account_person_applications.create(
          person_application: person_application
        )

        AccountApplications::Processor
          .new(account_application: account_application.reload)
          .process(async: async_submit)
        account_application.reload
      end

      private

      def validate
        unless person_application.persisted?
          errors << {
            user: 'A companion must have a person application to continue.'
          }
        end

        # guard against double #process
        unless person_application.external_id.present?
          errors << {
            user:
              'Sorry, something went wrong with your application. Please contact your Concierge.'
          }
        end

        # guard against double #process
        if account_application&.persisted? && account_application.tp_id
          errors << { account_application: 'was already submitted' }
        end
      end
    end
  end
end
