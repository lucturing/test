module Types
  class OverviewComingUpType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :transfers, [Types::TransferType], null: true
    field :possible_transactions, [Types::TransactionType], null: true
    field :errors, [Types::ErrorType], null: true
  end
end
