module Types
  class TransactionType < BaseObject
    description 'A transaction record'

    field :account, Types::AccountType, null: true, description: 'The account that owns this transaction'
    field :amount_in_cents, Integer, null: true, description: 'The amount of the transaction in cents'
    field :activity_type, String, null: true, description: 'The type of transaction activity'
    field :occurred_at, String, null: true, description: 'The date and time of occurrence in ISO8601'
    def occurred_at
      @object.occurred_at&.iso8601
    end

    field :id, ID, null: true, description: "The transaction's unique identifier"
    field :conversation, Types::ConversationType, null: true, description: "A conversation object with associated comments"
    field :name, String, null: true, description: "The user-editable name of the transaction"
    field :description, String, null: true, description: "The non-editable description of the transaction"
    field :pending, Boolean, null: true, description: "Indicator of pending vs posted state"
  end
end
