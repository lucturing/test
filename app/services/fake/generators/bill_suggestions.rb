module Fake
  module Generators
    class BillSuggestions
      attr_reader :source

      BUREAU_BILL_NAMES = [
        'Vz wireless',
        'Comcast',
        'AGI renters',
        'T-Mobile auto pay',
        'Netflix',
        'Nissan Web',
        'AAA mbrshp'
      ].freeze

      def initialize(source:)
        @source = source
      end

      def process
        records = rand(4..12).times.map do |n|
          d = rand(1..31).days.ago
          RecurringItemStream.create(
            source:,
            average_amount_in_cents: rand(1000..100_000),
            category: %w[Custom Kids Pets Utilities Subscriptions].sample,
            first_date: d,
            description: 'this is fake',
            frequency: %w[monthly weekly yearly].sample,
            is_active: true,
            last_amount_in_cents: rand(1000..100_000),
            last_date: d,
            merchant_name: n.odd? ? BUREAU_BILL_NAMES.sample : Faker::Company.name,
            status: 'active',
            transaction_ids: [],
            stream_id: SecureRandom.hex
          )
        end
        RecurringItemStreams::Enricher.new(items: records).process
      end
    end
  end
end
