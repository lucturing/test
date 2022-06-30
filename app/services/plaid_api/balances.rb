module PlaidApi
  class Balances
    # https://plaid.com/docs/api/products/#accounts-balance-get-request-options-min-last-updated-datetime
    # Capital One requires a "min_last_updated_datetime" field to complete balance requests.
    SPECIAL_SNOWFLAKE_ID = 'ins_128026'
    attr_accessor :counterparty, :realtime_balances

    def initialize(counterparty:, realtime_balances: false)
      @counterparty = counterparty
      @realtime_balances = realtime_balances
    end

    def token
      counterparty.plaid_access_token
    end

    def plaid_client
      @plaid_client ||= PlaidApi::Base.new(keyset: counterparty.plaid_client)
    end

    def fetch
      OpenStruct.new(fetch_with_retries || {})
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
      {
        response:
          if balances_supported && realtime_balances
            plaid_client.balances_api.get(
              token,
              options:
                if counterparty.plaid_institution_id == SPECIAL_SNOWFLAKE_ID
                  { min_last_updated_datetime: 2.days.ago.iso8601 }
                else
                  nil
                end
            )
          else
            plaid_client.accounts_api.get(token)
          end,
        retry: false,
        success: true
      }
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
    rescue *PlaidApi::Base::RESCUABLE => e
      error = PlaidApi::ApiError.new(error: e)

      # if we see any of these errors, fall back to Account product rather than Balances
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
    end

    def response_for_plaid_exception(error)
      if plaid_client.unlink_error_codes.include?(error.error_code)
        counterparty.flag_unlinked if counterparty.linked?
      elsif error.not_ready? || error.limited?
        return { response: { 'accounts' => [] }, retry: true, success: false }
      elsif error.plaid_server_error?
        SlackNotifier.send(
          "Plaid API Error for #{counterparty&.pfm_institution&.name} for Counterparty #{
            counterparty&.id
          } in PlaidAdapter::Account",
          eng: true
        )
      elsif error.institution_offline?
        # turn off notifier - not really needed.
        # SlackNotifier.send(
        #   "Institution Offline - #{counterparty&.pfm_institution&.name}",
        #   eng: true
        # )
      elsif error.item_removed?
        counterparty.flag_unlinked if counterparty.linked?
      else
        dont_log = error.credentials_dont_work?
        unless dont_log
          ErrorLog.create(
            source: counterparty,
            message: 'Counterparty Plaid Error in updater',
            location: "#{self.class}#response_for_plaid_exception",
            data: {
              counterparty_id: counterparty.id,
              error_msg: error.message
            }
          )
          Raven.capture_message(
            'Counterparty Plaid Error in updater',
            extra: {
              counterparty_id: counterparty.id,
              error_msg: error.message
            }
          )
        end
      end

      { response: OpenStruct.new { 'account' }, retry: false, success: false }
    end
  end
end
