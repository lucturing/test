module Mutations
  class CreateBillCounterparty < BaseMutation
    description 'Creates a bill counterparty'

    argument :account_id, ID, required: true
    argument :email, String, required: false
    argument :name, String, required: false
    argument :street_address_1, String, required: false
    argument :street_address_2, String, required: false
    argument :city, String, required: false
    argument :state, String, required: false
    argument :zipcode, String, required: false
    argument :external_account_id, String, required: false
    argument :merchant_code,
             String,
             required: false,
             description:
               'DEPRECATED: FIS is no longer used. The merchant code coming from external billpay systems (FIS)'
    argument :requested_payment_method,
             String,
             required: false,
             description:
               'DEPRECATED: Bill counterparties will be created as `tracked` regardless of requested payment method.'

    field :bill_counterparty, Types::BillCounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_id:,
      name: nil,
      street_address_1: nil,
      street_address_2: nil,
      city: nil,
      state: nil,
      zipcode: nil,
      external_account_id: nil,
      merchant_code: nil,
      requested_payment_method: nil,
      email: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            bill_counterparty: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      OpenStruct.new(bill_counterparty: nil, errors: [])
    end
  end
end
