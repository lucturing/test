# DEPRECATED: Retaining as reference for future account migrations
module FboMigration
  module Migrators
    class Settings < Base
      # BEGINNING_STATUS = FboPendingMigration.statuses[:settings_started]
      # SUCCESS_STATUS = FboPendingMigration.statuses[:settings_completed]
      # ERROR_STATUS = FboPendingMigration.statuses[:settings_error]
      BEGINNING_STATUS = nil
      SUCCESS_STATUS = nil
      ERROR_STATUS = nil

      def process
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

      def error_message(e)
        "Unable to migrate settings for user #{user.id}"
      end

      def migrate_subaccounts
        unless subaccount_migrator.process
          raise FboMigration::Error, 'Could not migrate subaccounts'
        end
      end

      def migrate_bills
        unless bill_migrator.process
          raise FboMigration::Error, 'Could not migrate bills'
        end
      end

      def migrate_rules
        unless rule_migrator.process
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
