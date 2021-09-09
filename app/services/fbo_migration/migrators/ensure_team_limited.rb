module FboMigration
  module Migrators
    class EnsureTeamLimited < Base
      def process
        from_account.team.update!(feature_limited: true)
      end
    end
  end
end
