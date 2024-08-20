module Accounts
  class RecurringIdentifier
    attr_reader :account, :flow

    def initialize(account:, flow: 'bill')
      @account = account
      @flow = flow
    end

    def items
      if flow == RecurringItemStreams::Bills::FLOW
        RecurringItemStreams::Bills.new(account:).items
      elsif flow == RecurringItemStreams::Paychecks::FLOW
        return [] if PaycheckStream.paychecks_enabled?

        RecurringItemStreams::Paychecks.new(account:).items
      end
    end

    def process
      items.map do |item|
        RecurringStreamUpserter.new(account:, data: item).process
      end
    end
  end
end
