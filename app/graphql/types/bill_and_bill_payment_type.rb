module Types
  class BillAndBillPaymentType < BaseObject
    description 'A bill and related bill payment'

    field :bill, Types::BillType, null: true
    field :bill_payment, Types::BillPaymentType, null: true
  end
end
