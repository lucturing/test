module PlaidApi
  class Balances < Base
    attr_accessor :token

    def initialize(token:)
      @token = token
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
          while info[:retry] == true && retry_count < 6 # allow 5 retries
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
          nil
        end
      end
    end

    def safe_fetch
      { response: accounts_api.get(token), retry: false, success: true }
    rescue *RESCUABLE => e
      response_for_plaid_exception(e)
    rescue ::JSON::ParserError => e
      # This is a Bad Gateway response, usually b/c i'm being rate limited but its not responding with a rate limit exception yet.
      AppMetric.today&.increment(metric: :account_rate_limit_count, amount: 1)
      response_for_plaid_exception(e)
    end
  end
end
