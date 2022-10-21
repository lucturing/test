module Types
  class AdminCardIssueRecordType < BaseObject
    description 'Card issue records'

    field :id, ID, null: true
    field :account_id, ID, null: true
    field :created_at, GraphQL::Types::ISO8601DateTime, null: true
    field :processed_at, GraphQL::Types::ISO8601DateTime, null: true
    field :card_id, ID, null: true
    field :user_id, ID, null: true
  end
end
