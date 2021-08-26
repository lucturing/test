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
          env: environment,
          client_id: client_id,
          secret: secret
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

    def public_token_api(keyset: 'radius')
      if keyset == 'zeta'
        zeta_client.item.public_token
      else
        client.item.public_token
      end
    end

    def auth_api(keyset: 'radius')
      keyset == 'zeta' ? zeta_client.auth : client.auth
    end

    def accounts_api(keyset: 'radius')
      keyset == 'zeta' ? zeta_client.accounts : client.accounts
    end

    def liabilities_api
      zeta_client.liabilities
    end

    def webhook_api(keyset: 'radius')
      item_api(keyset: keyset).webhook
    end

    def item_api(keyset: 'radius')
      keyset == 'zeta' ? zeta_client.item : client.item
    end

    def identity_api
      client.identity
    end

    def sandbox_item_api(keyset: 'radius')
      if keyset == 'zeta'
        zeta_client.sandbox.sandbox_item
      else
        client.sandbox.sandbox_item
      end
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
  end
end
