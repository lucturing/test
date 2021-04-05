module Mutations
  class CreateManualCounterparty < BaseMutation
    description 'Creates a counterparty from provided ACH data for transfers'

    argument :name, String, required: true
    argument :account_number, String, required: true
    argument :account_type, String, required: false
    argument :context, String, required: false
    argument :email, String, required: false
    argument :routing_number, String, required: true

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(
      name:,
      account_type: 'checking',
      routing_number:,
      account_number:,
      email: nil,
      context: PaySomeone::Query::CONTEXT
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
              name: name,
              account_type: account_type,
              routing_number: routing_number,
              account_number: account_number,
              email: email,
              context: context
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
