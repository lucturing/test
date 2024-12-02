module Accounts
  class RecurringIdentifier
    attr_reader :account, :flow

    def initialize(account:)
      @account = account
      @flow = flow
    end

    def items
      RecurringItemStreams::Bills.new(account:).items
    end

    def process
      records = []
      items.map do |item|
        up = RecurringStreamUpserter.new(account:, data: item)
        up.process
        records << up.item if up.item.persisted?
      end

      RecurringItemStreams::Enricher.new(items: records).process
    end
  end
end
