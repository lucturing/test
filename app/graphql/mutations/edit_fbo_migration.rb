module Mutations
  class EditFboMigration < BaseMutation
    description 'Edits the FBO migration status for a user'

    argument :status,
             Types::Enum::FboMigrationStatus,
             required: true, description: 'new status for migration'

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
      current_user.fbo_pending_migration&.update(status: status)

      return(
        OpenStruct.new(
          fbo_migration: FboMigration::Presenter.present(current_user),
          errors: []
        )
      )
    end
  end
end
