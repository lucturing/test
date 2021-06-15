module Mutations
  class CreateManualCounterparty < BaseMutation
    description 'Creates a counterparty from provided ACH data for transfers'

    argument :account_number, String, required: true
    argument :account_type, String, required: false
    argument :context, String, required: false
    argument :email, String, required: false
    argument :name, String, required: true
    argument :routing_number, String, required: true
    argument :account_id,
             ID,
             required: false,
             description: 'The ID of the account this counterparty is linked to'

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      account_number:,
      account_type: 'checking',
      context: PaySomeone::Query::CONTEXT,
      email: nil,
      name:,
      routing_number:,
      account_id: nil
    )
      unless current_user
        return(
          OpenStruct.new(
            counterparty: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end
      account =
        current_user.accounts.find_by(id: account_id) ||
          current_user.main_account
      creator =
        Counterparties::ManualCreator.new(
          user: current_user,
          account: account,
          params:
            OpenStruct.new(
              account_number: account_number,
              account_type: account_type,
              context: context,
              email: email,
              name: name,
              routing_number: routing_number
            )
        )
      creator.process

      if creator.counterparty.persisted?
        log_event(
          name: 'counterparty-created',
          source: 'Mutations::CreateManualCounterparty',
          data: { id: creator.counterparty.id }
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
          data: { errors: errors }
        )
        OpenStruct.new(counterparty: nil, errors: errors)
      end
    end
  end
end
