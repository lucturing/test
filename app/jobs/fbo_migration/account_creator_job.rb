module FboMigration
  class AccountCreatorJob < ActiveJob::Base
    queue_as :low

    # We don't need to retry, the canary the Creator class schedules should tell us if things go wrong
    # and the job death handler should tell us about unexpected failures
    sidekiq_options retry: false

    def perform(account_id: nil)
      if account_id.present?
        creator =
          FboMigration::Accounts::Creator.new(
            miser_account: Account.find(account_id)
          )
        creator.process
        if creator.errors.present?
          Canary::Escalations::Sre.notify(
            "Account #{account_id} could not be migrated to FBO account.",
            { account_id: account_id, errors: creator.errors }
          )
        end
      else
        accounts_to_migrate =
          Account
            .miser
            .not_closed
            .left_outer_joins(:object_migration_to)
            .joins(:fbo_pending_migrations)
            .where.not(fbo_pending_migrations: { completed_at: nil })
            .where(
              fbo_pending_migrations: {
                status: 'unstarted'
              },
              object_migration_to: {
                id: nil
              }
            )
            .having('COUNT(fbo_pending_migrations.id) > 1')
            .group('accounts.id')

        accounts_to_migrate
          .pluck(:id)
          .each do |account_id|
            self.class.perform_later(account_id: account_id)
          end
      end
    end
  end
end
