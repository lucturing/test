module FboMigration
  module Migrators
    class Settings < Base
      def migrate!
        migrate_subaccounts
        migrate_bills
        migrate_rules

        errors.blank?
      end

      private

      def errors
        subaccount_migrator.errors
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
