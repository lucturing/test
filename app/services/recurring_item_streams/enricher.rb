module RecurringItemStreams
  class Enricher
    attr_reader :items

    def initialize(items:)
      @items = items
    end

    def process
      data.map do |d|
        item = items.select { |i| i.id == d.id }.first
        next unless item

        item.update(
          bureau_enriched_at: Time.current,
          bureau_vendor_id: d.vendor_id,
          bureau_vendor_matcher_id: d.vendor_matcher_id,
          bureau_category: d.category,
          bureau_emoji: d.billpay_emoji
        )
      end
    end

    def data
      @data ||= Transactions::Bureau.new.enrich(data: enrichable_data)&.data
    end

    def enrichable_data
      items.map do |item|
        OpenStruct.new(
          id: item.id,
          name: item.merchant_name,
          original_name: item.merchant_name,
          amount_in_cents: item.average_amount_in_cents * (item.bill? ? -1 : 1)
        )
      end
    end
  end
end
