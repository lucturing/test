module Types
  class AdminEmailLogType < BaseObject
    description 'An email log'

    field :id, ID, null: true
    field :email, String, null: true
    field :mailer, String, null: true
    field :mailer_class, String, null: true

    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
    field :updated_at, String, null: true
    def updated_at
      @object.updated_at&.iso8601
    end

    field :user_id, ID, null: true
  end
end
