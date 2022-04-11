module Mutations
  class EditBillCounterparty < BaseMutation
    description 'Edits a bill counterparty'

    argument :id, ID, required: true
    argument :bill_id,
             ID,
             required: false,
             description:
               'The ID of a bill associated with the BillCounterparty being edited that the client wants reloaded and returned'
    argument :city, String, required: false
    argument :email, String, required: false
    argument :external_account_id, String, required: false
    argument :merchant_code,
             String,
             required: false,
             description:
               '(ACH only) The merchant code coming from external billpay systems (FIS)'
    argument :name, String, required: false
    argument :state, String, required: false
    argument :street_address_1, String, required: false
    argument :street_address_2, String, required: false
    argument :zipcode, String, required: false

    field :bill_counterparty, Types::BillCounterpartyType, null: true
    field :bill, Types::BillType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, **args)
      unless current_user
        return(
          OpenStruct.new(
            bill_counterparty: nil,
            bill: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      OpenStruct.new(bill_counterparty: nil, bill: nil, errors: [])
    end
  end
end
