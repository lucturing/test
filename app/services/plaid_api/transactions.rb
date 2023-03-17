module PlaidApi
  class Transactions < Base
    RETRY_LIMIT = 5
    attr_reader :supported_products

    def get_in_batches(access_token:, account_id:, from: 2.years.ago, to:)
      params = [
        access_token,
        from,
        to,
        { offset: 0, account_ids: [account_id] }
      ]
      data =
        fetch(
          access_token: access_token,
          from: from,
          to: to,
          options: {
            offset: 0,
            account_ids: [account_id]
          }
        )

      yield data
      total = data.total_transactions&.to_i || 0
      count = data.transactions&.count || 0

      while count < total
        params[3][:offset] = count
        data =
          fetch(
            access_token: params[0],
            from: params[1],
            to: params[2],
            options: {
              offset: params[3][:offset],
              account_ids: params[3][:account_ids]
            }
          )
        yield data
        count += data.transactions&.count || 0
      end
    end

    def get(access_token:, account_id:, from: nil, to: nil)
      params = [
        access_token,
        from,
        to,
        { offset: 0, account_ids: [account_id] }
      ]
      data =
        fetch(
          access_token: params[0],
          from: params[1],
          to: params[2],
          options: {
            offset: params[3][:offset],
            account_ids: params[3][:account_ids]
          }
        )
      transactions = data.transactions || []

      while transactions.length < data.total_transactions.to_i
        params[3][:offset] = transactions.length
        data = fetch(params)
        transactions += data.transactions
      end

      transactions
    end

    def fetch(access_token:, from: nil, to: nil, options: {})
      response =
        safe_fetch(
          access_token: access_token,
          from: from,
          to: to,
          options: options
        )
      if response[:success]
        response[:data]
      else
        if response[:retry]
          retry_count = 0
          while response[:retry] == true && retry_count <= RETRY_LIMIT
            begin
              response =
                safe_fetch(
                  access_token: access_token,
                  from: from,
                  to: to,
                  options: options
                )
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

    def safe_fetch(
      access_token:,
      from: 2.years.ago.to_date.iso8601,
      to: Time.current.to_date.iso8601,
      options: {}
    )
      request =
        Plaid::TransactionsGetRequest.new(
          {
            access_token: access_token,
            start_date: from.to_date.iso8601 || 2.years.ago.to_date.iso8601,
            end_date: to.to_date.iso8601 || 2.years.ago.to_date.iso8601,
            options: options
          }
        )
      response = client.transactions_get(request)
      set_supported_products(response.item)

      { data: response, retry: false, success: true }
    rescue Plaid::ApiError => e
      error = PlaidApi::ApiError.new(error: e)
      if error.invalid_id?
        { data: [], retry: false, success: false }
      else
        raise e
      end
    rescue Faraday::SSLError => e
      Raven.capture_message(
        'Plaid SSLError in Transactions',
        extra: {
          params: params,
          error_msg: e.message
        }
      )
      { data: [], retry: true, success: false }
    rescue ::JSON::ParserError, ::Faraday::ConnectionFailed, ::Faraday::SSLError
      { data: [], retry: true, success: false }
    end

    def set_supported_products(item)
      return if item.blank?

      billed_products = item.billed_products
      available_products = item.available_products
      return if billed_products.nil? || available_products.nil?

      @supported_products = billed_products + available_products
    end
  end
end
