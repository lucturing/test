module Transactions
  class Sync
    BUFFER_DAYS = 5
    attr_reader :account, :activity_events
    attr_accessor :transactions # accessor for ease of testing

    def initialize(account:)
      @account = account
      @transactions = []
      @activity_events = []
    end

    # allow nil sync so we dont force a blockage on treasury query for non-inclusive end date
    def process(from:, to: nil)
      api_client
        .fetch(from: from, to: to)
        .map do |t_data|
          t = Transactions::Upserter.new(account: account, data: t_data).process
          @transactions << t if t.persisted?
        end
      if transactions.present?
        Processor.new(transactions: transactions, account: account).process
      end
    end

    def api_client
      @api_client ||= Accounts::TransactionsFetcher.new(account: account)
    end
  end
end
