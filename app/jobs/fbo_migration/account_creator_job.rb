module FboMigration
  class AccountCreatorJob < ActiveJob::Base
    queue_as :low

    def perform(account_id: nil)
      if account_id.present?
        FboMigration::Accounts::Creator.new(
          miser_account: Account.find(account_id)
        )
      else
        accounts_to_migrate =
          Account
            .miser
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
            .distinct

        accounts_to_migrate
          .pluck(:id)
          .each do |account_id|
            self.class.perform_later(account_id: account_id)
          end
      end
    end
  end
end
