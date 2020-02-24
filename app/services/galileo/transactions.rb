module Galileo
  class Transactions < Base
    attr_reader :account, :response

    def initialize(account:)
      @account = account
    end

    def update(from:, to: Time.now.utc)
      transactions = []
      get(from: from, to: to).map do |t_data|
        transactions << Transactions::Upserter.new(account: account, data: t_data).process
      end
      last_trans_date = transactions.order(occurred_at: :desc).first&.occured_at || Time.now.utc
      account.cards.active.last.update(last_transaction_at: last_trans_date)

      if account.first_card_transaction_at.nil?
        first_trans = transactions.order(occurred_at: :asc).first
        account.mark_first_transaction(transaction: first_trans) if first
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