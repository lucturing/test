module Types
  class AdminTransfersPaginationType < BaseObject
    description 'The transfers and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :transfers, [Types::TransferType], null: true
    field :page_count, Integer, null: true
  end
end
