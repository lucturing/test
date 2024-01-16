module Astra
  module Accounts
    class Creator < Base
      attr_reader :user, :account

      def initialize(user:, account:)
        @user = user
        @account = account
      end

      def process
        ensure_authorization
        if response.success?
          account
            .account_ownerships
            .find_by(user: user)
            .update(astra_id: response.id)
        end
        # create api client tracking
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
