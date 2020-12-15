module Mutations
  class CreateBillCounterparty < BaseMutation
    description 'Creates a bill counterparty'

    argument :account_id, ID, required: true
    argument :name, String, required: true
    argument :street_address_1, String, required: true
    argument :street_address_2, String, required: false
    argument :city, String, required: true
    argument :state, String, required: true
    argument :zipcode, String, required: true
    argument :external_account_id, String, required: false

    field :bill_counterparty, Types::BillCounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_id:,
      name:,
      street_address_1:,
      street_address_2: nil,
      city:,
      state:,
      zipcode:,
      external_account_id: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            bill_counterparty: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      unless account = current_user.accounts.find_by(id: account_id)
        return(
          OpenStruct.new(
            bill_counterparty: nil,
            errors: [error_response('account_id', 'could not be found')]
          )
        )
      end

      creator = BillCounterparties::Creator.new
      bcp =
        creator.create(
          user: current_user,
          account: account,
          params: {
            name: name,
            street_address_1: street_address_1,
            street_address_2: street_address_2,
            city: city,
            state: state,
            zipcode: zipcode,
            external_account_id: external_account_id
          }
        )

      if bcp && bcp.persisted? && creator.errors.empty?
        log_event(
          name: 'bill-counterparty-created',
          source: 'Mutations::CreateBillCounterparty',
          data: { id: bcp.id }
        )
        OpenStruct.new(bill_counterparty: bcp, errors: [])
      else
        log_event(
          name: 'bill-counterparty-creation-failed',
          source: 'Mutations::CreateBillCounterparty',
          data: { errors: creator.errors.flatten }
        )
        OpenStruct.new(
          bill_counterparty: nil,
          errors:
            creator.errors.flatten.map do |e|
              error_response(e[:field], e[:error])
            end
        )
      end
    end
  end
end
