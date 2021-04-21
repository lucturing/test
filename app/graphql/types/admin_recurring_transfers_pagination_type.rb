module Types
  class AdminRecurringTransfersPaginationType < BaseObject
    description 'The recurring transfers and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :recurring_transfers, [Types::AdminRecurringTransferType], null: true
    field :page_count, Integer, null: true
  end
end
