module Canary
  module Domains
    class FboMigrations < Base
      def find_object
        AccountApplication.find_by(id: args.id)
      end

      def account_migration_checker
        previous_account = Account.find_by(id: args.previous_account_id)
        unless obj
          ErrorLog.create(
            data: args,
            location: self.class,
            message: 'AccountApplication could not be found'
          )
          return false
        end

        Monitors::FboMigrations::AccountMigrationChecker.new(
          account_application: obj, previous_account: previous_account
        ).process
      end
    end
  end
end
