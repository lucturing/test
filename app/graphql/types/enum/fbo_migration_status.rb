module Types
  module Enum
    class FboMigrationStatus < Base
      graphql_name 'FboMigrationStatus'
      description 'Potential statuses for an FBO migration'

      value FboMigration::Presenter::REQUIRES_OPT_IN
      FboPendingMigration.statuses.map { |(key, opt)| value opt }
    end
  end
end
