module FboMigration
  module Migrators
    class Funding < Base
      def migrate!
        ensure_subaccounts_migrated!
        migrate_counterparty_keys
        migrate_unprocessed_future_transfers
        migrate_recurring_transfers
      end

      private

      def ensure_subaccounts_migrated!
        unless active_subaccounts.all?(&:migration_to_completed?)
          raise FboMigration::Error,
                'Cannot proceed until all subaccounts have been migrated'
        end
      end

      def migrate_counterparty_keys
        unless counterparty_migrator.process
          raise FboMigration::Error, 'Could not create FBO counterparty keys'
        end
      end

      def migrate_unprocessed_future_transfers
        FboMigration::Migrators::Transfers.new(user: user).process
      end

      def migrate_recurring_transfers
        FboMigration::Migrators::RecurringTransfers.new(
          user: user,
          from_account: from_account,
          to_account: to_account
        ).migrate!
      end

      def counterparty_migrator
        Counterparties::KeyMigrator.new(user: user)
      end

      def active_subaccounts
        from_account.subaccounts.active.reload
      end
    end
  end
end
