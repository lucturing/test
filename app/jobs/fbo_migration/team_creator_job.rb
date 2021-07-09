module FboMigration
  class TeamCreatorJob < ActiveJob::Base
    class FailedToCreateTeam < StandardError; end
    queue_as :low

    def perform(account_application_id:)
      application = AccountApplication.find_by(id: account_application_id)
      raise SafeJobRetryError unless application&.account
      account = application.account

      # Return if we've already recorded the migration for this account/team.
      if account.migrated_from.present? || account.team&.migrated_from.present?
        return
      end

      primary = account.users.where(user_type: 'primary').first

      account.update!(team: nil) if account.team.present?
      creator =
        Teams::Creator.new(
          name: primary.team_name,
          members: account.users,
          accounts: [account],
          creator: primary
        )
      raise FailedToCreateTeam, creator.errors unless creator.create
      primary.accounts.miser.each do |old_account|
        old_account.complete_migration_to!(to: account)
        old_account.team.update!(feature_limited: true)
        old_account.team.complete_migration_to!(to: creator.result)
      end
    end
  end
end
