module Mutations
  class DeletePaycheck < BaseMutation
    description 'Archives a automation schema'

    argument :id,
             ID,
             required: true,
             description: 'The ID of the automation you are deleting'

    field :ok, Boolean, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:)
      Mutations::DeleteAutomation
        .new(object: nil, field: nil, context: context)
        .resolve(id: id)
    end
  end
end
