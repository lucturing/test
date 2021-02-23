module Types
  class AdminCheckDepositPaginationType < BaseObject
    description 'Check deposits and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :check_deposits, [Types::CheckDepositType], null: true
    field :page_count, Integer, null: true
  end
end
