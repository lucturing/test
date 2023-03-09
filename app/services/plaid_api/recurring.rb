module PlaidApi
  class Recurring < Base
    RETRY_LIMIT = 5

    def get(access_token:, account_ids:)
      response = safe_fetch(access_token, account_ids)
      if response[:success]
        response[:data]
      else
        if response[:retry]
          retry_count = 0
          while response[:retry] && retry_count <= RETRY_LIMIT
            begin
              response = safe_fetch(params)
            rescue StandardError
              retry_count += 1
              sleep(2)
              response = { retry: true }
            end
          end
          response[:data]
        else
          OpenStruct.new({ 'inflow_streams' => [], 'outflow_streams' => [] })
        end
      end
    end

    def safe_fetch(access_token, account_ids)
      request =
        Plaid::TransactionsRecurringGetRequest.new(
          { access_token: access_token, account_ids: account_ids }
        )
      response = client.transactions_recurring_get(request)
      { data: response, retry: false, success: true }
    rescue Faraday::SSLError,
           ::JSON::ParserError,
           ::Faraday::ConnectionFailed,
           ::Faraday::SSLError
      { data: [], retry: true, success: false }
    end
  end
end
