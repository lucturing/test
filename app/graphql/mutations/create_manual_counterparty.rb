module Mutations
  class CreateManualCounterparty < BaseMutation
    description 'Creates a counterparty from provided ACH data for transfers'

    argument :account_number, String, required: true
    argument :account_type, String, required: false
    argument :context, String, required: false
    argument :email, String, required: false
    argument :name, String, required: true
    argument :routing_number, String, required: true
    argument :payment_method,
             Types::Enum::TransferPaymentType,
             required: false,
             description:
               'Which method will be used to transfer funds to this counterparty (eg: wire, ach)'
    argument :bank_address,
             Types::Input::AddressInputType,
             required: false,
             description:
               'Address of the bank associated with this counterparty'
    argument :account_address,
             Types::Input::AddressInputType,
             required: false,
             description:
               'Address on the account associated with this counterparty'
    argument :bank_name,
             String,
             required: false,
             description: 'Name of the bank associated with this counterparty'
    argument :account_id,
             ID,
             required: false,
             description:
               '[Deprecated] The ID of the account this counterparty is linked to'

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_number:,
      account_type: 'checking',
      context: PaySomeone::Query::CONTEXT,
      email: nil,
      payment_method: 'ach',
      name:,
      routing_number:,
      account_id: nil,
      account_address: nil,
      bank_address: nil,
      bank_name: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            counterparty: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      creator =
        Counterparties::ManualCreator.new(
          user: current_user,
          params:
            OpenStruct.new(
              payment_method: payment_method,
              account_number: account_number,
              account_type: account_type,
              context: context,
              email: email,
              name: name,
              routing_number: routing_number,
              bank_address: bank_address,
              account_address: account_address,
              bank_name: bank_name
            )
        )
      creator.process

      if creator.counterparty.persisted?
        log_event(
          name: 'counterparty-created',
          source: 'Mutations::CreateManualCounterparty',
          data: {
            id: creator.counterparty.id
          }
        )
        OpenStruct.new(counterparty: creator.counterparty, errors: [])
      else
        errors =
          if creator.errors.present?
            creator.errors.map do |err|
              error_response(err.keys[0].to_s, err.values[0])
            end
          else
            model_errors(creator.counterparty)
          end

        log_event(
          name: 'counterparty-creation-failed',
          source: 'Mutations::CreateManualCounterparty',
          data: {
            errors: errors
          }
        )
        OpenStruct.new(counterparty: nil, errors: errors)
      end
    end
  end
end
