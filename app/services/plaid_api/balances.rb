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
      # client id and secret oddly are required here.
      request =
        Plaid::AccountsBalanceGetRequest.new(
          { access_token: token, client_id: client_id, secret: secret }
        )
      response =
        if balances_supported && realtime_balances
          client.accounts_balance_get(
            request,
            options:
              if counterparty.plaid_institution_id == SPECIAL_SNOWFLAKE_ID
                { min_last_updated_datetime: 2.days.ago.iso8601 }
              else
                nil
              end
          )
        else
          client.accounts_balance_get(request)
        end
      { response: response, retry: false, success: true }
    rescue Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      if balances_supported &&
           (
             error.product_not_supported? ||
               error.product_access_not_granted? ||
               error.institution_no_longer_supported?
           )
        counterparty.update(balances_supported: false)
        safe_fetch(balances_supported: false)
      else
        response_for_plaid_exception(error)
      end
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
      elsif error.not_ready? || error.limited?
        return(
          {
            response: OpenStruct.new(accounts: []),
            retry: true,
            success: false
          }
        )
      elsif error.plaid_server_error?
        SlackNotifier.send(
          "Plaid API Error for #{counterparty&.pfm_institution&.name} for Counterparty #{
            counterparty&.id
          } in PlaidAdapter::Account",
          eng: true
        )
      elsif error.item_removed?
        counterparty.flag_unlinked if counterparty.linked?
      else
        dont_log =
          error.credentials_dont_work? || error.product_not_supported? ||
            error.product_access_not_granted?
        unless dont_log
          Raven.capture_message(
            'Counterparty Plaid Error in updater',
            extra: {
              counterparty_id: counterparty.id,
              error_msg: error.message,
              error_code: error.error_code
            }
          )
        end
      end

      { response: OpenStruct.new { 'account' }, retry: false, success: false }
    end
  end
end
