module Astra
  module Accounts
    class Creator < Base
      attr_reader :user, :account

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

        if response.success?
          account
            .account_ownerships
            .find_by(user: user)
            .update(astra_id: response.id)

          # only need 1 api client tracking per account
          ApiClientTracking.find_or_create_by(
            source: account,
            api_client: api_client
          )
        end
      end

      def response
        vault_client.astra_accounts_api.create(
          access_token: user.astra_access_token,
          account_number: account.account_number,
          routing_number: account.routing_number,
          bank_account_type: 'checking',
          name: account.name,
          institution_id: Astra::Utils.institution_id
        )
      end
    end
  end
end
