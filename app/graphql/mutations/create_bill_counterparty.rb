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
               'The merchant code coming from external billpay systems (FIS)'
    argument :requested_payment_method, String, required: false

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

      unless account = current_user.accounts.find_by(id: account_id)
        return(
          OpenStruct.new(
            bill_counterparty: nil,
            errors: [error_response('account_id', 'could not be found')]
          )
        )
      end

      creator = nil
      bcp = nil
      params = {}

      if merchant_code
        creator = BillCounterparties::MerchantCreator.new
        params = {
          name: name,
          merchant_code: merchant_code,
          external_account_id: external_account_id,
          payment_method: 'ach',
          email: email
        }
      else
        creator = BillCounterparties::ManualCreator.new
        params = {
          name: name,
          street_address_1: street_address_1,
          street_address_2: street_address_2,
          city: city,
          state: state,
          zipcode: zipcode,
          external_account_id: external_account_id,
          payment_method: 'check',
          email: email
        }
      end

      bcp = creator.create(user: current_user, account: account, params: params)

      if bcp && bcp.persisted? && creator.errors.empty?
        if requested_payment_method
          bcp.update(requested_payment_method: requested_payment_method)
        end
        log_event(
          name: 'bill-counterparty-created',
          source: 'Mutations::CreateBillCounterparty',
          data: {
            id: bcp.id
          }
        )
        OpenStruct.new(bill_counterparty: bcp, errors: [])
      else
        log_event(
          name: 'bill-counterparty-creation-failed',
          source: 'Mutations::CreateBillCounterparty',
          data: {
            errors: creator.errors.flatten
          }
        )
        OpenStruct.new(
          bill_counterparty: nil,
          errors:
            creator
              .errors
              .flatten
              .map { |e| error_response(e[:field], e[:error]) }
        )
      end
    end
  end
end
