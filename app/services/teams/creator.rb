module Teams
  class Creator
    class CreateError < StandardError
    end

    attr_reader :errors

    def initialize(accounts: [], members: [], name: nil, creator: nil)
      @accounts = accounts
      @members = members
      @name = name
      @creator = creator
      @errors = []
    end

    def create
      create_team.tap { |success| assign_default_team_ids if success }
    end

    def result
      team.persisted? ? team : nil
    end

    private

    attr_reader :accounts, :name, :members, :creator

    def team
      @team ||=
        Team.new(
          name: name.presence || members.map(&:last_name).join(' '),
          creator: creator
        )
    end

    def create_team
      if accounts.map(&:team).any?
        errors << { accounts: 'cannot belong to multiple teams' }
        return false
      end

      if team.save
        team.members << members if members.present?
        team.accounts << accounts if accounts.present?
        generate_categories
        true
      else
        errors << team.errors.messages
        false
      end
    end

    def generate_categories
      Category.generate_for_team(team)
    end

    def assign_default_team_ids
      team.members.each do |user|
        if user.preferences['defaultTeamId'].blank?
          User
            .where(id: user.id)
            .update_all(
              "preferences = jsonb_set(preferences, '{defaultTeamId}', '#{team.id}')"
            )
          user.reload
        end
      end
    end
  end
end
