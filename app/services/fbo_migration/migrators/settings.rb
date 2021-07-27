module FboMigration
  module Migrators
    class Settings < Base
      BEGINNING_STATUS = FboPendingMigration.statuses[:settings_started]
      SUCCESS_STATUS = FboPendingMigration.statuses[:settings_completed]
      ERROR_STATUS = FboPendingMigration.statuses[:settings_error]

      def migrate!
        update_fbo_migration do
          migrate_subaccounts
          migrate_bills
          migrate_rules
        end

        errors.blank?
      end

      def errors
        @errors + subaccount_migrator.errors + bill_migrator.errors
      end

      private

      def begin_migration_status_change
        unless user.fbo_pending_migration&.opt_in_complete?
          raise FboMigration::Error,
                "User #{user.id} has not opted-in to FBO migration"
        end
        user.fbo_pending_migration.update!(status: self.class::BEGINNING_STATUS)
      end

      def complete_migration_status_change
        if errors.blank?
          user.fbo_pending_migration.update(status: self.class::SUCCESS_STATUS)
        else
          [user, *user.partners].each do |p|
            p.fbo_pending_migration&.update(status: self.class::ERROR_STATUS)
          end
        end
      end

      def error_message(e)
        "Unable to migrate settings for user #{user.id}"
      end

      def migrate_subaccounts
        unless subaccount_migrator.migrate!
          raise FboMigration::Error, 'Could not migrate subaccounts'
        end
      end

      def migrate_bills
        unless bill_migrator.migrate!
          raise FboMigration::Error, 'Could not migrate bills'
        end
      end

      def migrate_rules
        unless rule_migrator.migrate!
          raise FboMigration::Error, 'Could not migrate rules'
        end
      end

      def subaccount_migrator
        @subaccount_migrator ||=
          FboMigration::Migrators::Subaccounts.new(
            user: user,
            to_account: to_account,
            from_account: from_account
          )
      end

      def bill_migrator
        FboMigration::Migrators::Bills.new(
          user: user,
          to_account: to_account,
          from_account: from_account
        )
      end

      def rule_migrator
        FboMigration::Migrators::Rules.new(
          user: user,
          to_account: to_account,
          from_account: from_account
        )
      end
    end
  end
end
