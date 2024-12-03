module Types
  class CalendarEntryType < BaseObject
    description 'A bill and related bill payment'

    class ItemData < BaseObject
      field :amount_in_cents, Integer, null: true
      field :autopay, Boolean, null: true
      field :category, String, null: true
      field :due_date, GraphQL::Types::ISO8601Date, null: true
      field :emoji, String, null: true
      field :id, ID, null: true
      field :item_type, String, null: true
      field :name, String, null: true
      field :reserved_in_cents, Integer, null: true
      field :reserve_mode, String, null: true
      field :status, String, null: true
      field :underfunded, Boolean, null: true
      field :frequency, String, null: true
      field :owner, String, null: true
    end

    field :bill, Types::BillType, null: true
    field :bill_payment, Types::BillPaymentType, null: true
    field :item, ItemData, null: true
  end
end
