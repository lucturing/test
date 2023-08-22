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
        PASSWORD_RESET_REQUIRED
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

    def product_status(access_token:)
      request =
        Plaid::TransactionsGetRequest.new(
          {
            access_token: access_token,
            start_date: 1.month.ago.to_date.iso8601,
            end_date: Time.current.to_date.iso8601,
            options: {
              offset: 0
            }
          }
        )
      r = client.transactions_get(request)
      'ready'
    rescue ::Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      return 'unknown' unless error&.error_code
      result =
        if error.unlinked?
          'login_required'
        elsif error.invalid?
          'retry'
        elsif error.item_not_supported? || error.product_not_supported?
          'not_supported'
        elsif error.mfa_not_supported?
          'mfa_not_supported'
        elsif error.not_ready?
          'not_ready'
        elsif error.no_accounts?
          'offline'
        else
          'unknown'
        end
      if result == 'unknown'
        ErrorLog.create(
          location: "#{self.class}#product_status",
          message: 'Plaid Item status not handled',
          data: {
            error_code: error&.error_code.to_s,
            access_token: access_token
          }
        )
      end
      result
    end
  end
end
