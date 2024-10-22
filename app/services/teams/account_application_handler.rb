module Teams
  class AccountApplicationHandler
    attr_reader :team

    def initialize(application, account)
      @application = application
      @team = application.team
      @account = account
    end

    def assign!
      team.present? ? assign_to_team : create_new_team
    rescue Teams::Updater::UpdateError, Teams::Creator::CreateError => e
      notify_sre
      false
    end

    private

    attr_reader :application, :account

    def assign_to_team
      updater =
        Teams::Updater.new(team, accounts: [account], members: account.users)
      raise Teams::Updater::UpdateError, updater.errors unless updater.update
    end

    def create_new_team
      primary_user = account.users.first
      creator =
        Teams::Creator.new(
          name: if application.new_team_name.present?
                  application.new_team_name
                elsif account.individual?
                  primary_user.first_name
                else
                  primary_user.team_name
                end,
          accounts: [account],
          members: account.individual? ? account.users : application.users,
          creator: primary_user
        )

      raise Teams::Creator::CreateError, creator.errors unless creator.create

      @team = creator.result
    end

    def notify_sre
      Canary::Escalations::Sre.notify(
        "Failed to assign team to account ##{account&.id}",
        {
          account_id: account&.id,
          account_application_id: application.id,
          team_id: team&.id
        }
      )
    end
  end
end
