module Types
  class NetworkTransferType < BaseObject
    description 'A goal record'

    field :id, ID, null: true

    field :source_type, String, null: true
    field :source_id, ID, null: true
    field :target_type, String, null: true
    field :target_id, ID, null: true
    field :status, String, null: true
    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
    field :initiator, Types::UserType, null: true
  end
end
