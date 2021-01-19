module Types
  class DeviceTokenType < BaseObject
    description 'A device token'

    field :id, ID, null: true
    field :active, Boolean, null: true
    field :name, String, null: true
    field :platform, String, null: true
    field :token, String, null: true
    field :user_id, Integer, null: true

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
    field :updated_at, String, null: true
    def updated_at
      @object.updated_at&.iso8601
    end
  end
end
