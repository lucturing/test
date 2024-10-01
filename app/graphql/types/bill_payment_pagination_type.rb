module Types
  class BillPaymentPaginationType < BaseObject
    field :page, Integer, null: true
    field :per_page, Integer, null: true
    field :total, Integer, null: true
    field :bill_payments, [Types::BillPaymentType], null: true
  end
end
