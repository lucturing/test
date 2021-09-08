module CardEvents
  class Processor
    attr_reader :account, :card_events

    def initialize(account:, card_events:)
      @account = account
      @card_events = card_events
    end

    def process
      true
    end
  end
end
