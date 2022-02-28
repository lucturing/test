# DEPRECATED: Retaining as reference for future account migrations
module FboMigration
  module Migrators
    class Funding < Base
      # BEGINNING_STATUS = FboPendingMigration.statuses[:funding_started]
      # SUCCESS_STATUS = FboPendingMigration.statuses[:funding_completed]
      # ERROR_STATUS = FboPendingMigration.statuses[:funding_error]
      BEGINNING_STATUS = nil
      SUCCESS_STATUS = nil
      ERROR_STATUS = nil

      def process
        update_fbo_migration do
          ensure_subaccounts_migrated!
          migrate_counterparty_keys
          migrate_unprocessed_future_transfers
          migrate_recurring_transfers
        end
        errors.blank?
      end

      private

      def beginning_status
        status || BEGINNING_STATUS
      end

      def success_status
        if status === FboPendingMigration.statuses[:partner_funding_started]
          FboPendingMigration.statuses[:partner_funding_completed]
        else
          SUCCESS_STATUS
        end
      end

      def error_message(_error)
        "Unable to migrate funding entities for user #{user.id}"
      end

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
        ).process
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
