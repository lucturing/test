module Transactions
  class Sync
    BUFFER_DAYS = 1
    attr_reader :account, :from, :to
    attr_accessor :transactions

    def initialize(account:, from:, to: nil)
      @account = account
      @transactions = []
      @from = from
      @to = to
    end

    def api_client
      @api_client ||= Accounts::TransactionsFetcher.new(account: account)
    end

    def tx_data
      @tx_data ||= api_client.fetch(from: from, to: to)
    end

    def grouped_sets
      @grouped_tx_data = tx_data.group_by { |td| td['type'] }
    end

    def type_order
      return @type_order if @type_order
      @type_order = [TranEvent::HOLD_KEY, TranEvent::RELEASE_KEY]
      @type_order += grouped_sets.keys - type_order
      @type_order
    end

    def process
      return unless tx_data.present?

      upsert_sets

      if transactions.present?
        Processor.new(transactions: transactions, account: account).process
      end
    end

    def upsert_sets
      type_order.map do |value|
        upsert_set(value)

        # between each type, just wait a second to give holds, then hold release
        # then clearance events time to process and get their stuff updated
        # and the WAL to catch up
        sleep(1)
      end
    end

    def upsert_set(tx_type)
      (grouped_sets[tx_type] || []).map { |td| upsert(td) }
    end

    def upsert(td)
      processor = td['trace_id'] ? TranEvents::Upserter : Transactions::Upserter

      tx = processor.new(account: account, data: td).process

      # dont use &. cuz it may be `false`
      @transactions << tx if tx && tx.persisted?
    end
  end
end
