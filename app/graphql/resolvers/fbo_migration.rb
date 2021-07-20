module Resolvers
  class FboMigration < BaseResolver
    type Types::FboMigrationType, null: true

    def resolve
      return nil unless current_user
      ::FboMigration::Presenter.present(current_user)
    end
  end
end
