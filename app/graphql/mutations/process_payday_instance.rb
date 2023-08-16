module Mutations
  class ProcessPaydayInstance < BaseMutation
    description 'Forces processing of a automation instance by a user'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation instance to process'
    argument :idempotency_key,
             ID,
             required: false,
             description: 'Idempotency key'

    field :payday_instance,
          Types::AutomationInstanceType,
          null: true,
          description: 'DEPRECATED'
    field :automation_instance, Types::AutomationInstanceType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, idempotency_key: nil)
      Mutations::ProcessAutomationInstance
        .new(object: nil, field: nil, context: context)
        .resolve(id: id, idempotency_key: idempotency_key)
    end
  end
end
