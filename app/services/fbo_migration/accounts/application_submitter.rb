module FboMigration
  module Accounts
    class ApplicationSubmitter
      attr_reader :errors

      def initialize(user_pa:, partner_pa:)
        @user_pa = user_pa
        @partner_pa = partner_pa
        @errors = []
      end

      def process
        return nil unless valid?
        unless account_application.save
          log_error
          return nil
        end
        monitor_submission
        submit_application
        jorb
        success?
      end

      def valid?
        validate
        errors.blank?
      end

      def success?
        account_application.tp_id.present?
      end

      def status
        account_application.status
      end

      def account_application
        @account_application ||=
          AccountApplication.new(
            user_ids: [user.id, partner.id].compact,
            status: 'pending',
            product: AccountApplication::PRODUCT,
            bank_client: user_pa.bank_client,
            person_application_ids: [user_pa.id, partner_pa.id]
          )
      end

      private

      attr_reader :user_pa, :partner_pa

      def validate
        return if @validated

        unless [user, partner].all?(&:present?)
          errors << { user: 'must be present' }
        end

        unless [user_pa, partner_pa].all? { |pa| pa.external_id.present? }
          errors << { user: 'missing valid person application id' }
        end

        if account_application&.persisted? && account_application.tp_id
          errors << { account_application: 'was already submitted' }
        end
        @validated = true
      end

      def log_error
        ErrorLog.create(
          source: account_application,
          data: { user_id: user.id, partner_id: partner.id },
          location: "#{self.class.name}#process",
          message: 'application_creation_failed'
        )
      end

      def monitor_submission
        Canary::Feeder.trigger(
          'account_applications.submission_checker',
          {
            id: account_application.id,
            async: true,
            wait_until: 5.minutes.from_now
          }
        )
      end

      def submit_application
        retry_count = 0
        while account_application.tp_id.nil? && retry_count <= 5
          response =
            account_application.vault_client.apply_api.create(
              idempotency_key: account_application.idempotency_key,
              params: submission_params
            )
          if response.success? && response.data.id
            account_application.update(
              response: response.status,
              status: response.data.status,
              tp_id: response.data.id
            )
          else
            ErrorLog.create(
              source: account_application,
              data: response.to_h.merge(retry_count: retry_count),
              location: "#{self.class.name}#process",
              message: 'application_submission_failed'
            )
            retry_count += 1
          end
        end
      end

      def jorb
        # FboMigration::AccountApplicationUpdaterJob.perform_later(
        #   id: account_application.id
        # )
      end

      def user
        @user ||= user_pa.user
      end

      def partner
        @partner ||= partner_pa.user
      end

      def submission_params
        {
          primary_person_application_id: user_pa.external_id,
          product: account_application.product,
          person_applications:
            account_application.person_applications.map do |app|
              { id: app.external_id, roles: %w[owner signer] }
            end
        }
      end
    end
  end
end
