module Types
  class OverviewComingUpType < BaseObject
    field :transfers, [Types::TransferType], null: true
    field :transactions, [Types::TransactionType], null: true
    field :errors, [Types::ErrorType], null: true
  end
end
