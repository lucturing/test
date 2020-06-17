module PlaidApi
  class Base
    def client
      @client ||=
        ::Plaid::Client.new(
          env: environment,
          client_id: client_id,
          secret: secret,
          public_key: public_key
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

    def webhook_api
      item_api.webhook
    end

    def item_api
      client.item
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
