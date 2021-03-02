module Types
  class AdminBillsPaginationType < BaseObject
    field :id, ID, null: true
    def id
      SecureRandom.hex
    end
    field :bills, [Types::BillType], null: true
    field :page_count, Integer, null: true
  end
end
