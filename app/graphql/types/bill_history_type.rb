module Types
  class BillHistoryType < BaseObject
    field :page, Integer, null: true
    field :per_page, Integer, null: true
    field :total, Integer, null: true
    field :items, [BillHistoryItemType], null: true
  end
end
