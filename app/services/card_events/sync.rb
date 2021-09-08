module CardEvents
  class Sync
    BUFFER_DAYS = 2
    attr_reader :account
    attr_accessor :card_events # accessor for ease of testing

    def initialize(account:)
      @account = account
      @card_events = []
    end

    # allow nil sync so we dont force a blockage on treasury query for non-inclusive end date
    def process(from:, to: nil)
      upstream_data(from: from, to: to).map do |data|
        ce = CardEvents::Upserter.new(account: account, data: data).process
        @card_events << ce if ce.persisted?
      end

      if card_events.present?
        Processor.new(card_events: card_events, account: account).process
      end
    end

    def upstream_data(from:, to: nil)
      Accounts::CardEventsFetcher
        .new(account: account)
        .fetch(from: from, to: to)
    end
  end
end
