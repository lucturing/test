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

      enrichment =
        Transactions::Bureau.new.enrich(
          data: card_events.select { |ce| !ce.enriched_at }
        )
      if enrichment.status == 200
        enrichment.data.map do |ce_data|
          next unless ce_data && ce_data.id
          selected =
            card_events.select { |ce| ce.id.to_i == ce_data.id.to_i }.first
          selected&.update(
            clean_name:
              ce_data.vendor_name ||
                ce_data.clean_name.split(' ').map(&:capitalize).join(' '),
            enriched_at: Time.current
          )
        end
      end

      card_events.map do |ce|
        Processor.new(card_event: ce, account: account).process
      end
    end

    def upstream_data(from:, to: nil)
      Accounts::CardEventsFetcher
        .new(account: account)
        .fetch(from: from, to: to)
    end
  end
end
