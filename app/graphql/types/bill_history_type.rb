module Types
  class BillHistoryType < BaseObject
    class BillHistoryItemType < BaseObject
      description "An item in a bill's history (either a transaction or skipped payment)"
      field :id, ID, null: true
      field :itemType, String, null: true
      field :name, String, null: true
      field :date, GraphQL::Types::ISO8601Date, null: true
      field :amountInCents, Integer, null: true
      field :category, String, null: true
      field :ownership, String, null: true
    end

    field :page, Integer, null: true
    field :per_page, Integer, null: true
    field :items, [BillHistoryItemType], null: true
  end
end
