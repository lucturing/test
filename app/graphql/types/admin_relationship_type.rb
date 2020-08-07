module Types
  class AdminRelationshipType < BaseObject
    field :id, ID, null: true
    field :status, String, null: true
    field :active_at, String, null: true
    def active_at
      @object.active_at&.iso8601
    end

    field :ended_at, String, null: true
    def ended_at
      @object.ended_at&.iso8601
    end
    field :admin_notes, [Types::AdminNoteType], null: true
  end
end
