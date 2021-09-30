module Fraud
  class CounterpartySync
    attr_reader :counterparty

    def initialize(counterparty:)
      @counterparty = counterparty
    end

    def process
      true
    end
  end
end
