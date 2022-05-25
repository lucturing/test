module PlaidApi
  class Transactions < Base
    RETRY_LIMIT = 5
    attr_reader :supported_products

    def product_status(access_token:)
      r =
        transactions_api.get(
          access_token,
          1.month.ago,
          Time.current,
          { offset: 0 }
        )
      'ready'
    rescue ::Plaid::InvalidInputError
      'offline'
    rescue ::Plaid::ItemError => e
      return 'unknown' unless e&.error_code
      result =
        case e&.error_code.to_s
        when 'ITEM_LOGIN_REQUIRED'
          'login_required'
        when 'INVALID_REQUEST'
          'retry'
        when 'ITEM_NOT_SUPPORTED'
          'not_supported'
        when 'MFA_NOT_SUPPORTED'
          'mfa_not_supported'
        when 'PRODUCT_NOT_READY'
          'not_ready'
        when 'PRODUCTS_NOT_SUPPORTED'
          'offline'
        when 'NO_ACCOUNTS'
          'offline'
        else
          'unknown'
        end
      if result == 'unknown'
        ErrorLog.create(
          location: "#{self.class}#product_status",
          message: 'Plaid Item status not handled',
          data: {
            error_code: e&.error_code.to_s,
            access_token: access_token
          }
        )
      end
      result
    end

    def get_in_batches(access_token:, account_id:, from: 2.years.ago, to:)
      params = [
        access_token,
        from,
        to,
        { offset: 0, account_ids: [account_id] }
      ]

      data = fetch(params)
      yield data
      total = data['total_transactions']&.to_i || 0
      count = data['transactions']&.count || 0

      while count < total
        params[3][:offset] = count
        data = fetch(params)
        yield data
        count += data['transactions']&.count || 0
      end
    end

    def get(access_token:, account_id:, from: 2.years.ago, to:)
      params = [
        access_token,
        from,
        to,
        { offset: 0, account_ids: [account_id] }
      ]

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
        set_supported_products(response[:data])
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
          set_supported_products(response[:data])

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

    def set_supported_products(data)
      @supported_products ||=
        begin
          item = data[:item]
          return if item.blank?

          billed_products = item[:billed_products]
          available_products = item[:available_products]
          return if billed_products.nil? || available_products.nil?

          billed_products + available_products
        end
    end
  end
end
