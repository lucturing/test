# DEPRECATED
module Resolvers
  class FboMigration < BaseResolver
    type Types::FboMigrationType, null: true

    def resolve
      nil
    end
  end
end
