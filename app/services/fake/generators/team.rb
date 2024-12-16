module Fake
  module Generators
    class Team
      attr_reader :persona, :teams, :errors, :options

      def initialize(persona:, opts: {})
        @persona = persona
        @options = OpenStruct.new(opts)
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
          elsif persona == 'family_with_five_members_for_alexis'
            Teams::FamilyWithFiveMembersForAlexis.new(not_team_member: options.not_team_member)
          elsif persona == 'multi_account_family'
            Teams::MultiAccountFamily.new(
              not_team_member: options.not_team_member
            )
          end

        creator.generate
        @teams = creator.teams.map(&:reload)

        # in case reading hasnt caught up yet in the DB
        max = 0
        while max < 5 && teams.map(&:accounts).flatten.count != teams.count
          teams.map(&:reload)
          sleep(1)
        end

        accounts.map do |a|
          if options.include_bills
            ::Fake::Generators::Bills.new(source: a).process
          end
          if options.include_goals
            ::Fake::Generators::Goals.new(source: a).process
          end
          if options.include_bill_suggestions
            ::Fake::Generators::BillSuggestions.new(source: a).process
          end
          Statement.create(
            url: 'Very important document.pdf',
            account_id: a.id,
            scope: 'tax_document',
            date: Time.current.beginning_of_year.to_date,
            access_token: 'cf416b363b538e49c4b363c9937b757a',
            name: '2023 1099-INT'
          )
        end
      end

      def accounts
        teams.map(&:accounts).flatten
      end
    end
  end
end
