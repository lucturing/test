module PlaidApi
  class Transactions < Base
    RETRY_LIMIT = 5

    def get(access_token:, account_id:, from: 2.years.ago, to:)
      params = [access_token, from, to, { offset: 0, account_ids:  }]

      data = fetch(params)
      transactions = data['transactions'] || []

      while transactions.length < data['total_transactions'].to_i
        params[3][:offset] = transactions.length
        data = fetch(params)
        transactions += data['transactions']
      end
      

      transactions
    end

    def fetch(params)
      response = safe_fetch(params)
      if response[:success]
        response[:data]
      else
        if response[:retry]
          retry_count = 0
          while response[:retry] == true && retry_count <= RETRY_LIMIT
            begin
              response = safe_fetch(params)
            rescue StandardError
              retry_count += 1
              sleep(2) # yes, actually sleep for 2 seconds - Plaid is throttling
              response = { retry: true }
            end
          end
          response[:data]
        else
          # simulated plaid response
          { 'transactions' => [], 'total_transactions' => 0 }
        end
      end
    end

    def safe_fetch(params)
      { data: transactions_api.get(*params), retry: false, success: true }
    rescue *RESCUABLE => e
      ErrorLog.new
    rescue ::JSON::ParserError, ::Faraday::ConnectionFailed, ::Faraday::SSLError
      { data: [], retry: true, success: false }
    end
  end
end
