module Types
  class CatchUpBillPaymentsResponseType < BaseObject
    field :ach_completion_date, GraphQL::Types::ISO8601Date, null: true
    field :bill_payments, [Types::BillPaymentType], null: true
  end
end
