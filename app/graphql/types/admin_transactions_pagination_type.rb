module Types
  class AdminTransactionsPaginationType < BaseObject
    description 'The transactions and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :transactions, [Types::AdminTransactionType], null: true
    field :page_count, Integer, null: true
    field :total_transactions, Integer, null: true
  end
end
