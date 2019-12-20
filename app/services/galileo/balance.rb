module Galileo
  class Balance < Base
    attr_accessor :account, :response, :balance_data

    def initialize(account:)
      @account = account
    end

    def update
      fetch_balance
      Handlers::UpdateBalance.new(
        account: account,
        data: balance_data
      )
    end

    def fetch_balance
      request_log = GalileoApiLog.create(source: account).reload
      @response = client.post(
        resource: 'getBalance',
        data: {
          'transactionId' => request_log.transaction_id,
          'accountNo' => account.account_number.to_s
        }
      )

      if response.success?
        @balance_data = OpenStruct.new(response.data.response['response_data'])
      else
        @balance_data = OpenStruct.new
      end

      request_log.update(
        status: response.data.response['status_code'],
        status_code: response.status,
        response_data: response.data
      )
    end
  end
end