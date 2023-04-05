module Fake
  module Generators
    class Bills
      attr_reader :source

      def initialize(source:)
        @source = source
      end

      def process
        rand(3..6).times do
          freq = %w[monthly weekly yearly].sample
          day_one = freq == 'weekly' ? rand(1..7) : rand(1..28)

          creator =
            ::Bills::Creator.new(
              user: source.users.first,
              data: {
                account_id: source.id,
                amount_in_cents: rand(1000..100_000),
                frequency: freq,
                day_one: day_one,
                month_one: rand(1..12),
                reserve_mode: 'manual',
                starts_on: 1.week.from_now.to_date.iso8601,
                name: Faker::Company.name,
                emoji: %w[🏆 🎯 🎉 🎁 🎈].sample,
                category:
                  ::BillSuggestion
                    .new(plaid_recurring_stream: nil)
                    .zeta_category_map
                    .values
                    .sample
              }
            )
          creator.create
        end
      end
    end
  end
end
