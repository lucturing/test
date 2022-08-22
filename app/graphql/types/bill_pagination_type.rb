module Types
  class BillPaginationType < BaseObject
    field :page, Integer, null: true
    field :per_page, Integer, null: true
    field :total, Integer, null: true
    field :bills, [Types::BillType], null: true
  end
end
