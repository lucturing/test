module Types
  class BillReserveIndexType < BaseObject
    description 'Data needed to render top-level info about a users reserved bills'

    class BillReserveIndexScheduleType < BaseObject
      field :emoji, String, null: true
      field :due_date, GraphQL::Types::ISO8601Date, null: true
    end

    class BillReserveIndexSubReserveType < BaseObject
      field :reserve_balance_in_cents, Integer, null: true
      field :reserve_target_in_cents, Integer, null: true
      field :upcoming_bill_payments, [Types::BillPaymentType], null: true
    end

    field :total_reserve_balance_in_cents, Integer, null: true
    field :total_reserve_target_in_cents, Integer, null: true
    field :schedule, [BillReserveIndexScheduleType], null: true
    field :smart_reserve, BillReserveIndexSubReserveType, null: true
    field :flex_reserve, BillReserveIndexSubReserveType, null: true
  end
end
