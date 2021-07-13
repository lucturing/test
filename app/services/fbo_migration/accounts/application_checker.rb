module FboMigration
  module Accounts
    class ApplicationChecker
      attr_reader :account_application, :response, :account, :team

      delegate :vault_client, to: :account_application
      delegate :success?, to: :response

      def initialize(account_application:, team_id:)
        @account_application = account_application
        @team = Team.find_by(id: team_id)
      end

      ###########################################################################
      # #process will be called multiple times in the lifecycle during
      # application submission, polling, and status updates. Ensure idempotentcy.
      ###########################################################################
      def process
        return nil unless account_application&.tp_id
        @response = vault_client.apply_api.get(id: account_application.tp_id)
        handle_success if success?
      end

      def status
        response&.data&.status
      end

      private

      def handle_success
        data = response.data

        unless data&.status
          re_enqueue_job
          return
        end

        account_application.update(
          status: data.status,
          kyc_status: data.bankdata&.fetch('kyc_person_status', {}) || {}
        )

        if data.status.in?(
             [Treasury::Utils::REJECTED_STATUS, Treasury::Utils::MANUAL_REVIEW]
           )
          handle_unexpected_status
        elsif data.account_id.present?
          handle_approved
        else
          re_enqueue_job(wait: 30.seconds)
        end
      end

      def handle_unexpected_status
        Canary::Escalations::Sre.notify(
          "FBO account received status #{
            response.data.status
          } for existing Miser users",
          { account_application_id: account_application.id }
        )
      end

      def handle_approved
        if Account.not_demo.where(tp_id: response.data.account_id).exists?
          return
        end
        account = create_account_from_approval

        unless account&.persisted?
          unless Account.not_demo.where(tp_id: response.data.account_id).exists?
            ErrorLog.create(
              data: { account_application_id: account_application.id },
              location: self.class.name,
              message: 'Account could not be created.',
              source: account_application
            )
          end
          return false
        end

        account_application.update(
          account_id: account.id, status: Treasury::Utils::APPROVED_STATUS
        )
        account_application.users.map do |user|
          ::Accounts::OwnerAssigner.new(account: account, user: user).process
        end
        FboMigration::Accounts::TeamAssigner.new(account: account, team: team)
          .assign!
        account
      end

      def re_enqueue_job(wait: 0.seconds)
        FboMigration::AccountApplicationUpdaterJob.set(wait: wait)
          .perform_later(id: account_application.id)
      end

      def create_account_from_approval
        account_data =
          vault_client.account_api.get(id: response.data.account_id)&.data
        return nil unless account_data&.id

        # bomb out if the account already exists
        return nil if Account.find_by(tp_id: account_data.id)

        begin
          @account =
            account_application.create_account(
              tp_id: account_data.id,
              mask: account_data.account_number.to_s.split('').last(4).join(''),
              last_available_balance: account_data.available_balance || 0,
              name: account_data.name,
              tp_funded: account_data.funded,
              tp_locked: account_data.locked,
              tp_type: account_data.account_type,
              status: account_data.status,
              initially_funded_at: account_data.funded ? Time.current : nil,
              bank_client: account_application.bank_client
            )
          HiddenTemple::Account.new(account: @account).upsert
          @account
        rescue ActiveRecord::RecordNotUnique # its already in flight
          return nil
        end
      end
    end
  end
end
