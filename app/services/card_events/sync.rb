module CardEvents
  class Sync
    module Transactions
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
          api_client
            .fetch(from: from, to: to)
            .map do |data|
              t = CardEvents::Upserter.new(account: account, data: data).process
              @card_events << t if t.persisted?
            end
          if card_events.present?
            Processor.new(card_events: card_events, account: account).process
          end
        end

        def api_client
          @api_client ||= Accounts::CardEvents.new(account: account)
        end
      end
    end
  end
end
