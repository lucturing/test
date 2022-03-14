module Types
  class TransactionStatusType < BaseObject
    description 'A single step in a transactions lifecycle'

    field :description,
          String,
          null: true,
          description:
            'Human-readable description of transaction status at this time'

    field :timestamp,
          GraphQL::Types::ISO8601DateTime,
          null: true,
          description: 'The datetime for display in ISO8601'
  end
end
