module Types
  class AlertType < BaseObject
    field :id, ID, null: true
    field :ids, [ID], null: true
    field :title, String, null: true
    field :subtitle, String, null: true
    field :event, String, null: true
    field :source_id, ID, null: true
    field :source_type, String, null: true
    field :status, String, null: true
    field :actioned_at, String, null: true
    def actioned_at
      @object.actioned_at&.iso8601
    end
    field :dismissed_at, String, null: true
    def dismissed_at
      @object.dismissed_at&.iso8601
    end
    field :expires_at, String, null: true
    def expires_at
      @object.expires_at&.iso8601
    end
    field :expired_at, String, null: true
    def expired_at
      @object.expired_at&.iso8601
    end

    field :source, Types::Union::AlertSource, null: true
  end
end
