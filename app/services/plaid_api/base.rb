module PlaidApi
  class Base
    attr_reader :keyset

    def initialize(keyset:)
      @keyset = keyset
    end

    RESCUABLE = [
      ::Plaid::ItemError,
      ::Plaid::InvalidInputError,
      ::Plaid::InvalidRequestError,
      ::Plaid::PlaidAPIError,
      ::Plaid::PlaidError
    ]

    def unlink_error_codes
      %w[
        ITEM_LOGIN_REQUIRED
        NO_ACCOUNTS
        INVALID_REQUEST
        INVALID_ACCESS_TOKEN
        ITEM_NOT_SUPPORTED
        MFA_NOT_SUPPORTED
      ]
    end

    def client
      @client ||=
        if keyset.to_s == 'lcb'
          ::Plaid::Client.new(
            env: ENV.fetch('PLAID_ENV').to_sym,
            client_id: ENV.fetch('PLAID_CLIENT_ID'),
            secret: ENV.fetch('PLAID_SECRET')
          )
        elsif keyset.to_s == 'zeta'
          ::Plaid::Client.new(
            env: ENV.fetch('ZETA_PLAID_ENV').to_sym,
            client_id: ENV.fetch('ZETA_PLAID_CLIENT_ID'),
            secret: ENV.fetch('ZETA_PLAID_SECRET')
          )
        else
          raise Exception.new("#{keyset} is not a valid Plaid client")
        end
    end

    def public_token_api
      client.item.public_token
    end

    def auth_api
      client.auth
    end

    def accounts_api
      client.accounts
    end

    def balances_api
      # TODO: Adjust to only use this API endpoint in async operations as it is s l o w
      # client.accounts.balance
      # Falling back to the accounts endpoint for now as this is causing timeouts.
      client.accounts
    end

    def liabilities_api
      client.liabilities
    end

    def transactions_api
      client.transactions
    end

    def webhook_api
      item_api.webhook
    end

    def item_api
      client.item
    end

    def identity_api
      client.identity
    end

    def sandbox_item_api
      client.sandbox.sandbox_item
    end
  end
end
