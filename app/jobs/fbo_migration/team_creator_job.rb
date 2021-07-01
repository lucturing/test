module FboMigration
  class TeamCreatorJob < ActiveJob::Base
    class FailedToCreateTeam < StandardError; end
    queue_as :low

    def perform(account_application_id:)
      application = AccountApplication.find_by(id: account_application_id)
      raise SafeJobRetryError unless application&.account
      account = application.account
      account.update!(team: nil) if account.team.present?
      creator =
        Teams::Creator.new(
          name: "#{account.users.first.team_name} (New)",
          members: account.users,
          accounts: [account],
          creator: account.users.where(user_type: 'primary').first
        )
      raise FailedToCreateTeam, creator.errors unless creator.create
    end
  end
end
