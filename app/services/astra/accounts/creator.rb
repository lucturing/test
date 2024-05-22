module Astra
  module Accounts
    class Creator
      include Astra::Vaultable
      include Astra::Authorizable

      attr_reader :user, :account, :errors

      def initialize(user:, account:)
        @user = user
        @account = account
        @errors = []
      end

      def process
        if account.account_ownerships.find_by(user: user).astra_id.present?
          return false
        end

        ensure_authorization
        return false if errors.any?
        if response.success? && response.data.id
          account
            .account_ownerships
            .find_by(user: user)
            .update(astra_id: response.data.id)

          # only need 1 api client tracking per account
          ApiClientTracking.find_or_create_by(
            source: account,
            api_client: Astra::Utils.api_client
          )
        else
          ErrorLog.create(
            location: "#{self.class.name}#process",
            message: 'Account could not be added to Astra',
            data:
              response.data.to_h.merge(
                user_id: user.id,
                account_id: account.id
              ),
            source: account,
            escalation: ErrorLog::SRE_ESCALATION
          )
        end
      end

      def response
        @response ||=
          vault_client.astra_accounts_api.create(
            access_token: user.astra_access_token,
            account_number: account.account_number,
            routing_number: account.routing_number,
            bank_account_type: 'checking',
            name: user.name,
            institution_id: Astra::Utils.institution_id
          )
      end
    end
  end
end
