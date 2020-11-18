module Types
  class NoteType < BaseObject
    description 'A note about something'

    field :id, ID, null: true, description: 'The ID of the note'
    field :body, String, null: true, description: 'The body of the note'
    field :creator_id, ID, null: true, description: 'The note creator ID'
    field :creator, Types::UserType, null: true, description: 'The note creator'
    field :source_id, ID, null: true, description: 'The source ID of the note'
    field :source_type,
          String,
          null: true, description: 'The source type of the note'
  end
end
