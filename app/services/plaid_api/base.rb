module PlaidApi
  class Base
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
        ::Plaid::Client.new(
          env: environment, client_id: client_id, secret: secret
        )
    end

    def zeta_client
      @client ||=
        ::Plaid::Client.new(
          env: ENV.fetch('ZETA_PLAID_ENV').to_sym,
          client_id: ENV.fetch('ZETA_PLAID_CLIENT_ID'),
          secret: ENV.fetch('ZETA_PLAID_SECRET')
        )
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

    def liabilities_api
      client.liabilities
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

    private

    def environment
      ENV.fetch('PLAID_ENV').to_sym
    end

    def client_id
      ENV.fetch('PLAID_CLIENT_ID')
    end

    def secret
      ENV.fetch('PLAID_SECRET')
    end

    def public_key
      ENV.fetch('PLAID_PUBLIC_KEY')
    end
  end
end
