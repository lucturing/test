require 'plaid'

module PlaidApi
  class Base
    attr_reader :keyset

    def initialize(keyset: 'zeta')
      @keyset = keyset
    end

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

    def client_id
      ENV.fetch('ZETA_PLAID_CLIENT_ID') if keyset.to_s == 'zeta'
    end

    def secret
      ENV.fetch('ZETA_PLAID_SECRET') if keyset.to_s == 'zeta'
    end

    def configuration
      return @configuration if @configuration
      @configuration = Plaid::Configuration.new
      @configuration.server_index =
        Plaid::Configuration::Environment[ENV.fetch('PLAID_ENV').to_s]
      @configuration.api_key['PLAID-CLIENT-ID'] = client_id
      @configuration.api_key['PLAID-SECRET'] = secret
      @configuration
    end

    def client
      @client ||= Plaid::PlaidApi.new(Plaid::ApiClient.new(configuration))
    end
  end
end
