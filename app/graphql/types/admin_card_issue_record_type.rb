module Types
  class AdminCardIssueRecordType < BaseObject
    description 'Card issue records'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :created_at, String, null: true
    def created_at
      @object.created_at&.iso8601
    end
    field :processed_at, String, null: true
    def processed_at
      @object.processed_at&.iso8601
    end

    field :user_id, ID, null: true
  end
end
