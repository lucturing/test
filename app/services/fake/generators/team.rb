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
            Teams::Personal.new(not_team_member: options.not_team_member)
          elsif persona == 'joint'
            Teams::Joint.new(not_team_member: options.not_team_member)
          elsif persona == 'joint_and_individual'
            Teams::Joint.new(
              include_individual_accounts: true,
              not_team_member: options.not_team_member
            )
          elsif persona == 'family'
            Teams::Family.new(not_team_member: options.not_team_member)
          end

        creator.generate
        @teams = creator.teams.map(&:reload)
        accounts.map do |a|
          ::Fake::Generators::Bills.new(source: a).process if include_bills
          ::Fake::Generators::Goals.new(source: a).process if include_goals
          if include_bill_suggestions
            ::Fake::Generators::BillSuggestions.new(source: a).process
          end
        end
      end

      def accounts
        teams.map(&:accounts).flatten
      end
    end
  end
end
