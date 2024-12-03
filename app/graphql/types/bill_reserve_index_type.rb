module Types
  class BillReserveIndexType < BaseObject
    description 'Data needed to render top-level info about a users reserved bills'

    class BillReserveIndexScheduleType < BaseObject
      field :id, ID, null: true
      field :item_type, String, null: true
      field :bill_id, ID, null: true
      field :emoji, String, null: true
      field :due_date, GraphQL::Types::ISO8601Date, null: true
      field :status, String, null: true
    end

    class BillReserveIndexSubReserveType < BaseObject
      field :reserve_balance_in_cents, Integer, null: true
      field :reserve_target_in_cents, Integer, null: true
      field :upcoming_bills, [Types::BillType], null: true
    end

    field :total_reserve_balance_in_cents, Integer, null: true
    field :total_reserve_target_in_cents, Integer, null: true
    field :schedule, [BillReserveIndexScheduleType], null: true
    field :smart_reserve, BillReserveIndexSubReserveType, null: true
    field :flex_reserve, BillReserveIndexSubReserveType, null: true
  end
end
