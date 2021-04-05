module Mutations
  class EditBillCounterparty < BaseMutation
    description 'Edits a bill counterparty'

    argument :id, ID, required: true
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
               '(ACH only) The merchant code coming from external billpay systems (FIS)'

    argument :bill_id,
             ID,
             required: false,
             description:
               'The ID of a bill associated with the BillCounterparty being edited that the client wants reloaded and returned'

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
      bcp =
        BillCounterparty.find_by(
          id: id, account_id: current_user.accounts.pluck(:id)
        )
      unless bcp
        return(
          OpenStruct.new(
            bill_counterparty: nil,
            bill: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      bill = bcp.bills.find_by(id: args[:bill_id])

      if bcp.tp_registered_at.present?
        return(
          OpenStruct.new(
            bill_counterparty: bcp,
            bill: bill,
            errors: [error_response('id', 'can no longer be edited')]
          )
        )
      end

      bcp.update(
        name: args[:name] || bcp.name,
        street_address_1: args[:street_address_1] || bcp.street_address_1,
        street_address_2: args[:street_address_2] || bcp.street_address_2,
        city: args[:city] || bcp.city,
        state: args[:state] || bcp.state,
        zipcode: args[:zipcode] || bcp.zipcode,
        merchant_code: args[:merchant_code] || bcp.merchant_code,
        external_account_id:
          args[:external_account_id] || bcp.external_account_id,
        email: args[:email] || bcp.email
      )

      bill = bill.reload if bill

      if bcp.activatable?
        response =
          Treasury::BillCounterparty.new.create(
            params: bcp.tp_registration_params
          )

        if response.data&.id.present?
          bcp.update(tp_id: response.data.id, tp_registered_at: Time.now.utc)
          bcp.update_bills_from_activation
          log_event(
            name: 'bill-counterparty-edited',
            source: 'Mutations::EditBillCounterparty',
            data: { id: bcp.id, activated: true, **args }
          )
          OpenStruct.new(bill_counterparty: bcp, bill: bill&.reload, errors: [])
        else
          log_event(
            name: 'bill-counterparty-edited',
            source: 'Mutations::EditBillCounterparty',
            data: {
              id: bcp.id, activated: false, **args, tp_data: response.data
            }
          )
          OpenStruct.new(
            bill_counterparty: bcp,
            bill: bill,
            errors: [
              error_response(
                'id',
                'Sorry, this bill cant be activated at this time.'
              )
            ]
          )
        end
      else
        log_event(
          name: 'bill-counterparty-edited',
          source: 'Mutations::EditBillCounterparty',
          data: { id: bcp.id, activated: false, **args }
        )
        OpenStruct.new(bill_counterparty: bcp, bill: bill, errors: [])
      end
    end
  end
end
