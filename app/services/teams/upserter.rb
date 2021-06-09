module Teams
  class Upserter
    def initialize(team, accounts: [], members: [], name: nil, creator: nil)
      @team = team
      @accounts = accounts
      @members = members
      @name = name
      @creator = creator
    end

    def upsert
      team.present? ? operator.update : operator.create
    end

    def errors
      operator.errors
    end

    private

    attr_reader :team, :accounts, :members, :name, :creator

    def operator
      @operator ||=
        if team.present?
          Teams::Updater.new(
            team,
            name: name, accounts: accounts, members: members
          )
        else
          Teams::Creator.new(
            name: name, accounts: accounts, members: members, creator: creator
          )
        end
    end
  end
end
