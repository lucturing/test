module Accounts
  class RecurringIdentifier
    attr_reader :account, :flow

    def initialize(account:, flow: 'bill')
      @account = account
      @flow = flow
    end

    def items
      if flow == RecurringItemStreams::Bills::FLOW
        RecurringItemStreams::Bills.new(account: account).items
      elsif flow == RecurringItemStreams::Paychecks::FLOW
        RecurringItemStreams::Paychecks.new(account: account).items
      end
    end

    def process
      items.map do |item|
        RecurringStreamUpserter.new(account: account, data: item).process
      end
    end
  end
end
