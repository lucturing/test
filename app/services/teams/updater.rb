module Teams
  class Updater
    class UpdateError < StandardError; end
    attr_reader :errors

    def initialize(team, accounts: [], members: [], name: nil)
      @team = team
      @accounts = accounts
      @members = members
      @name = name
      @creator = creator
      @errors = []
    end

    def update
      # Taking an additive-only approach here to avoid
      # accidentally removing user or account access.
      Team.transaction do
        add_accounts if accounts.any?
        add_members if members.any?
        update_team if name.present?
      end
      errors.blank?
    rescue UpdateError
      false
    end

    def result
      team
    end

    private

    attr_reader :accounts, :name, :members, :creator, :team

    def update_team
      errors << team.errors.messages unless team.update(name: name)
    end

    def add_accounts
      new_accounts = accounts - team.accounts
      puts "accounts: #{new_accounts}"
      if new_accounts.map(&:team).any?
        errors << { accounts: 'cannot belong to multiple teams' }
        raise UpdateError
      end
      team.accounts << new_accounts if new_accounts.any?
    end

    def add_members
      new_members = members - team.members
      team.members << new_members if new_members.any?
    end
  end
end
