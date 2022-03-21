module Types
  class TransactionStatusType < BaseObject
    description "A single step in a transaction's lifecycle"

    field :description,
          String,
          null: true,
          description:
            'Human-readable description of what transaction status was/is at this stage'
    field :timestamp,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'The datetime for display in ISO8601'
    field :position,
          Integer,
          null: true,
          description: 'The position this item should be displayed in'
    field :active,
          Boolean,
          null: true,
          description:
            'Whether or not this item is the current "active" step in the lifecycle'
  end
end
