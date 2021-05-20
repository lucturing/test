module Types
  class AdminBillPaymentsPaginationType < BaseObject
    description 'Payments and page count'
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :payments, [Types::BillPaymentType], null: true
    field :transfers, [Types::TransferType], null: true
    field :page_count, Integer, null: true
  end
end
