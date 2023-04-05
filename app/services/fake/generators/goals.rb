module Fake
  module Generators
    class Goals
      attr_reader :source

      def initialize(source:)
        @source = source
      end

      def process
        rand(3..6).times do
          ::Goals::Creator.new(
            user: source.users.first,
            data: {
              nickname: Faker::Company.bs,
              emoji: %w[🏆 🎯 🎉 🎁 🎈].sample,
              target_amount_in_cents: rand(1000..100_000),
              target_date: Time.now + rand(100..10_000).days,
              account_id: source.id,
              goal_type: %w[custom wedding vacation car emergency family].sample
            }
          ).create
        end
      end
    end
  end
end
