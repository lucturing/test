module FboMigration
  module Migrators
    class Funding < Base
      def migrate!
        # ensure subaccounts have been migrated
        # move user's linked counterparties
        counterparty_migrator.process
        # move user's unprocessed transfers
        # move user's recurring transfers
      end

      private

      def counterparty_migrator
        Counterparties::KeyMigrator.new(user: user)
      end
    end
  end
end
