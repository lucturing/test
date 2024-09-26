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
      items.map do |item|
        RecurringStreamUpserter.new(account:, data: item).process
      end
    end
  end
end
