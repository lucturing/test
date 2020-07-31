module Transactions
  class Sync
    attr_reader :account, :activity_events
    attr_accessor :transactions # accessor for ease of testing

    def initialize(account:)
      @account = account
      @transactions = []
      @activity_events = []
    end

    def process(from:, to: Time.now.utc)
      api_client.fetch(from: from, to: to).map do |t_data|
        @transactions <<
          Transactions::Upserter.new(account: account, data: t_data).process
      end
      if transactions
        Processor.new(transactions: transactions, account: account).process
      end
    end

    def api_client
      @api_client ||= Accounts::Transactions.new(account: account)
    end
  end
end
