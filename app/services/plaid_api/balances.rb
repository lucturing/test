module PlaidApi
  class Balances < Base
    # https://plaid.com/docs/api/products/#accounts-balance-get-request-options-min-last-updated-datetime
    # Capital One requires a "min_last_updated_datetime" field to complete balance requests.
    SPECIAL_SNOWFLAKE_ID = 'ins_128026'
    attr_accessor :counterparty, :realtime_balances

    def initialize(counterparty:, realtime_balances: false, keyset: 'zeta')
      @counterparty = counterparty
      @realtime_balances = realtime_balances
      @keyset = keyset
    end

    def token
      counterparty.plaid_access_token
    end

    def fetch
      fetch_with_retries
    end

    def fetch_with_retries
      info = safe_fetch

      if info[:success]
        info[:response]
      else
        if info[:retry]
          retry_count = 0
          while info[:retry] == true && retry_count < 6
            # allow 5 retries
            begin
              info = safe_fetch
              retry_count += 1
            rescue StandardError
              retry_count += 1
              sleep(1) # Yes, actually sleep for a second to wait for throttling to pass
              info = { retry: true }
            end
          end
          info[:response]
        else
          OpenStruct.new('accounts' => [])
        end
      end
    end

    def safe_fetch(balances_supported: true)
      if realtime_balances
        request =
          Plaid::AccountsBalanceGetRequest.new(
            {
              access_token: token,
              client_id: client_id,
              secret: secret,
              options:
                if counterparty.plaid_institution_id == 'ins_128026'
                  { min_last_updated_datetime: 2.days.ago.iso8601 }
                else
                  nil
                end
            }
          )

        response = client.accounts_balance_get(request)
        { response: response, retry: false, success: true }
      else
        request = Plaid::AccountsGetRequest.new({ access_token: token })
        response = client.accounts_get(request)
        { response: response&.accounts, retry: false, success: true }
      end
    rescue Plaid::ApiError => e
      response_for_plaid_exception(PlaidApi::ApiError.new(error: e))
    rescue Faraday::TimeoutError, Faraday::ConnectionFailed
      { response: nil, retry: true, success: false }
    rescue Faraday::SSLError => e
      Raven.capture_message(
        'Plaid SSLError in Balances',
        extra: {
          counterparty_id: counterparty.id,
          error_msg: e.message
        }
      )
      { response: nil, retry: true, success: false }
    end

    def response_for_plaid_exception(error)
      if unlink_error_codes.include?(error.error_code)
        counterparty.flag_unlinked if counterparty.linked?
      elsif error.not_ready? || error.limited? || error.server_error?
        return(
          {
            response: OpenStruct.new(accounts: []),
            retry: true,
            success: false
          }
        )
      elsif error.item_removed?
        counterparty.flag_unlinked if counterparty.linked?
      else
        dont_log =
          error.credentials_dont_work? || error.product_not_supported? ||
            error.product_access_not_granted? || error.institution_offline? ||
            error.institution_no_longer_supported? || error.plaid_server_error?
        unless dont_log
          raise error.error # the original error
        end
      end

      { response: OpenStruct.new { 'account' }, retry: false, success: false }
    end
  end
end
