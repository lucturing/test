module FboMigration
  module Migrators
    class Bills < Base
      def migrate!
        # similar to the RT migrator -
        # carry over bills,
        # generate the new schedule.
        # archive the existing bill and
        # cancel any upcoming payments.
      end
    end
  end
end
