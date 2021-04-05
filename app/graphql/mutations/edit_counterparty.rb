module Mutations
  class EditCounterparty < BaseMutation
    description 'Edit a counterparty'

    argument :id, ID, required: true
    argument :email, String, required: false
    argument :name, String, required: false
    argument :scope, String, required: false

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil, scope: nil, email: nil)
      unless current_user
        return(
          OpenStruct.new(
            counterparty: nil,
            errors: [error_response('user', 'must be signed in')]
          )
        )
      end

      cp = current_user.counterparties.find_by(id: id)

      unless cp
        return(
          OpenStruct.new(
            counterparty: nil,
            errors: [error_response('id', 'could not be found')]
          )
        )
      end

      cp.scope = scope if scope.present?
      cp.name = name if name.present?
      cp.email = email if email.present?
      cp.save

      OpenStruct.new(counterparty: cp, errors: [])
    end
  end
end
