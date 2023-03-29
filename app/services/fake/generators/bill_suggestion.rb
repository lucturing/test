module Fake
  module Generators
    class BillSuggestion
      attr_reader :source

      def initialize(source:)
        @source = source
      end

      def process
        rand(4..12).times do
          d = rand(1..31).days.ago
          objs <<
            RecurringItemStream.create(
              source: source,
              average_amount_in_cents: rand(1000..100_000),
              category: %w[Custom Kids Pets Utilities Subscriptions].sample,
              first_date: d,
              description: 'this is fake',
              frequency: %w[monthly weekly yearly].sample,
              is_active: true,
              last_amount_in_cents: rand(1000..100_000),
              last_date: d,
              merchant_name: Faker::Company.name,
              status: 'active',
              transaction_ids: [],
              stream_id: SecureRandom.hex
            )
        end
      end
    end
  end
end
