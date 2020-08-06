module Mutations
  module Admin
    class CreateAdminComment < BaseMutation
      argument :source_id, ID, required: true
      argument :source_type, String, required: true
      argument :body, String, required: true

      field :admin_note, Types::AdminNoteType, null: true
      field :errors, [Types::ErrorType], null: true

      def resolve(source_id:, source_type:, body:)
        unless current_admin
          return(
            OpenStruct.new(
              admin_note: nil,
              errors: [error_response('admin', 'must be signed in')]
            )
          )
        end
        source = source_type.constantize.find_by(id: source_id)

        unless source
          return(
            OpenStruct.new(
              admin_note: nil,
              errors: [error_response('source_id', 'could not be found')]
            )
          )
        end
        note =
          AdminNote.create(source: source, creator: current_admin, body: body)

        if note.persisted?
          OpenStruct.new(admin_note: note, errors: [])
        else
          OpenStruct.new(admin_note: note, errors: model_errors(note))
        end
      end
    end
  end
end
