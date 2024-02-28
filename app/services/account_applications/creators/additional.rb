module AccountApplications
  module Creators
    class Additional
      attr_reader :account_application,
                  :errors,
                  :response,
                  :person_application,
                  :account,
                  :kyc_model,
                  :async_submit

      def initialize(
        person_application:,
        account:,
        kyc_model: Alloy::Utils::ZETA_ADDITIONAL_MODEL,
        async_submit: true
      )
        @person_application = person_application
        @account = account
        @kyc_model = kyc_model
        @async_submit = async_submit
        @errors = []
      end

      def original_account_application
        @original_account_application ||= account.account_application
      end

      def process
        validate
        return false if errors.present?

        begin
          account_application.save
        rescue ActiveRecord::RecordNotUnique => e
          Raven.capture_message(e)

          errors << {
            account_application:
              "could not be saved: #{
                account_application.errors.full_messages.join(', ')
              }"
          }
          return false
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
          return false
        end

        account_application.account_person_applications.create(
          person_application: person_application
        )

        AccountApplications::Processor
          .new(account_application: account_application.reload)
          .process(async: async_submit)
        account_application.reload
      end

      def account_application
        return @account_application if @account_application
        @account_application =
          AccountApplication.new(
            result_account: account,
            status: 'pending',
            product: original_account_application.product,
            bank_client: original_account_application.bank_client,
            skip_notifications: false,
            account_type: original_account_application.account_type,
            application_type: AccountApplication::ADDITIONAL_KEY,
            kyc_model: kyc_model,
            idempotency_key:
              "additional-application-#{account.id}-#{person_application.user_id}",
            team_id: original_account_application.account.team.id
          )

        @account_application
      end

      private

      def validate
        unless person_application.persisted?
          errors << {
            user: 'A user must have a person application to continue.'
          }
        end

        unless person_application.user.can_apply_for_account?
          errors << { user: "Sorry, you aren't able to join this account." }
        end

        unless person_application.external_id.present?
          errors << {
            user:
              'Sorry, something went wrong with your application. Please contact your Concierge.'
          }
        end

        if account_application&.persisted? && account_application.tp_id
          errors << { account_application: 'was already submitted' }
        end
      end
    end
  end
end
