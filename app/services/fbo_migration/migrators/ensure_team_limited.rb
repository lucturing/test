module FboMigration
  module Migrators
    class EnsureTeamLimited < Base
      def process
        user.fbo_pending_migration.update(status: status) if status.present?
        from_account.team.update!(feature_limited: true)
      end
    end
  end
end
