module Types
  class NoteType < BaseObject
    description 'A note about something'

    field :id, ID, null: true, description: 'The ID of the note'
    field :body, String, null: true, description: 'The body of the note'

    field :created_at,
          String,
          null: true, description: 'Timestamp of when the note was created'
    def created_at
      @object.created_at.iso8601
    end

    field :creator_id, ID, null: true, description: 'The note creator ID'
    field :creator, Types::UserType, null: true, description: 'The note creator'
    field :source_id, ID, null: true, description: 'The source ID of the note'
    field :source_type,
          String,
          null: true, description: 'The source type of the note'
  end
end
