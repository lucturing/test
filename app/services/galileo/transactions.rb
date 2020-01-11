module Galileo
  class Transactions < Base
    attr_reader :account, :response

    def initialize(account:)
      @account = account
    end

    def update(from:, to: Time.now.utc)
      get(from: from, to: to).map do |t_data|
        Transactions::Upserter.new(account: account, data: t_data).process
      end
    end

    def get(from:, to: Time.now.utc)
      request_log = GalileoApiLog.create(source: account).reload
      @response = client.post(
        resource: 'getTransHistory',
        data: {
          'transactionId' => request_log.transaction_id,
          'accountNo' => account.decrypted_account_number(
            decrypter: Admin.system_account,
            reason: 'transaction query'
          ),
          'startDate' => from.strftime("%Y-%m-%d"),
          'endDate' => to.strftime("%Y-%m-%d")
        }
      )

      if response.success?
        response.data.response.dig('response_data', 'transactions', 'transaction') || []
      else
        []
      end
    end
  end
end