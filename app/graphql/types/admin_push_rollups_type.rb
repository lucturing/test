module Types
  class AdminPushRollupsType < BaseObject
    description 'Push notifications rollup'

    field :id, ID, null: true
    field :event, String, null: true
    field :status, String, null: true

    field :delivered_body, String, null: true
    field :delivered_title, String, null: true
    field :user_id, ID, null: true

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
    field :enqueued_at, String, null: true
    def enqueued_at
      @object.enqueued_at&.iso8601
    end
    field :delivered_at, String, null: true
    def delivered_at
      @object.delivered_at&.iso8601
    end
    field :updated_at, String, null: true
    def updated_at
      @object.updated_at&.iso8601
    end
  end
end
