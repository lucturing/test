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
      create_team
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
  end
end
