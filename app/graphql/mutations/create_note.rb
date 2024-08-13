module Mutations
  class CreateNote < BaseMutation
    description 'Creates a note about a source'

    argument :body, String, required: true, description: 'What the note says'
    argument :source_id,
             ID,
             required: true,
             description: 'The ID of the source object'
    argument :source_type,
             Types::Enum::NoteSourceType,
             required: true,
             description: 'The ID of the source object'

    field :source, Types::Union::NoteSource, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(body:, source_id:, source_type:)
      unless current_user
        return(
          OpenStruct.new(
            source: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      source_class = source_type.constantize
      source =
        source_class.find_by(
          account_id: current_user.accounts.map(&:id),
          id: source_id
        )

      unless source.present?
        return(
          OpenStruct.new(
            source: nil,
            errors: [error_response('source_id', 'could not be found')]
          )
        )
      end
      if source.respond_to?(:user_notes)
        source.user_notes.create(body:, creator: current_user)
      else
        source.notes.create(body:, creator: current_user)
      end

      source.update(has_notes: true) if source.is_a?(Tran)

      OpenStruct.new(source:, errors: [])
    end
  end
end
