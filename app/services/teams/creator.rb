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
      create_team.tap do |success|
        if success
          assign_default_team_ids
          set_up_default_features
          issue_zeta_tags
        end
      end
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
        true
      else
        errors << team.errors.messages
        false
      end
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

    def issue_zeta_tags
      if team.individual?
        team.members.each do |user|
          Users::GenerateDefaultZetaTag.new(user: user).process
        end
      end
    end

    def set_up_default_features
      TeamFeature.set_up_for(team)
    end
  end
end
