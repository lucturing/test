module Mutations
  class EditFboMigration < BaseMutation
    description 'Edits the FBO migration status for a user'

    argument :status,
             Types::Enum::FboMigrationStatus,
             required: true,
             description: 'new status for migration'

    field :fbo_migration, Types::FboMigrationType, null: true
    field :errors,
          [Types::ErrorType],
          null: true,
          description: 'Any errors encountered while editing migration status'

    def resolve(status:)
      unless current_user
        return(
          OpenStruct.new(
            fbo_migration: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless current_user.accounts.fbo.present?
        return(
          OpenStruct.new(
            fbo_migration: nil,
            errors: [
              error_response('user', 'must have an FBO account opened for them')
            ]
          )
        )
      end

      # TODO: call FBO migration updater service
      migrator = FboMigration::Migrator.new(user: current_user, status: status)
      migrator.process

      return(
        OpenStruct.new(
          fbo_migration:
            FboMigration::Presenter.present(
              current_user,
              errors: migrator.errors
            ),
          errors:
            migrator.errors.map do |e|
              { path: %w[attributes migration], message: e }
            end
        )
      )
    end
  end
end
