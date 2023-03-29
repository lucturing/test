module Fake
  module Generators
    class Team
      attr_reader :persona,
                  :teams,
                  :include_goals,
                  :include_bills,
                  :errors,
                  :include_bill_suggestions

      def initialize(persona:, opts: {})
        @persona = persona
        options = OpenStruct.new(opts)
        @include_bills = options.include_bills
        @include_goals = options.include_goals
        @include_bill_suggestions = options.include_bill_suggestions
        @teams = []
        @errors = []
      end

      def process
        creator =
          if persona == 'individual'
            Teams::Personal.new
          elsif persona == 'joint'
            Teams::Joint.new
          elsif persona == 'joint_and_individual'
            Teams::JointAndPersonal.new
          elsif persona == 'family'
            Teams::Family.new
          end

        creator.generate
        @teams = creator.teams.map(&:reload)
        generate_bills if include_bills
        generate_goals if include_goals
        generate_suggestions if include_bill_suggestions
      end

      def accounts
        teams.map(&:accounts).flatten
      end

      def generate_suggestions
        if include_bill_suggestions
          accounts.map do |a|
            ::Fake::Generators::BillSuggestion.new(source: a).process
          end
        end
      end

      def generate_bills
        accounts.map do |account|
          rand(3..6).times do
            freq = %w[monthly weekly yearly].sample
            day_one = freq == 'weekly' ? rand(1..7) : rand(1..28)

            creator =
              Bills::Creator.new(
                user: account.users.first,
                data: {
                  account_id: account.id,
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
            @errors << creator.errors if creator.errors.present?
          end
        end
      end

      def generate_goals
        accounts.map do |account|
          rand(3..6).times do
            Goals::Creator.new(
              user: account.users.first,
              data: {
                nickname: Faker::Company.bs,
                emoji: %w[🏆 🎯 🎉 🎁 🎈].sample,
                target_amount_in_cents: rand(1000..100_000),
                target_date: Time.now + rand(100..10_000).days,
                account_id: account.id,
                goal_type: %w[
                  custom
                  wedding
                  vacation
                  car
                  emergency
                  family
                ].sample
              }
            ).create
          end
        end
      end
    end
  end
end
