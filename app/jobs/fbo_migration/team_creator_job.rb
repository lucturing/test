module FboMigration
  class TeamCreatorJob < ActiveJob::Base
    class FailedToCreateTeam < StandardError; end
    queue_as :low

    def perform(account_application_id:)
      application = AccountApplication.find_by(id: account_application_id)
      raise SafeJobRetryError unless application&.account
      account = application.account
      primary = account.users.where(user_type: 'primary').first

      return if primary.accounts.miser.all? { |a| a.team&.feature_limited }

      account.update!(team: nil) if account.team.present?
      creator =
        Teams::Creator.new(
          name: primary.team_name,
          members: account.users,
          accounts: [account],
          creator: primary
        )
      raise FailedToCreateTeam, creator.errors unless creator.create
      primary.accounts.miser.each do |account|
        account.team.update!(feature_limited: true)
      end
    end
  end
end
