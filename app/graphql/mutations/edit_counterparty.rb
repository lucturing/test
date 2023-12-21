module Mutations
  class EditCounterparty < BaseMutation
    description 'Edit a counterparty'

    argument :id, ID, required: true
    argument :email, String, required: false
    argument :name, String, required: false
    argument :scope, String, required: false
    argument :address,
             Types::Input::AddressInputType,
             required: false,
             description:
               'Address on the account associated with this counterparty'

    field :counterparty, Types::CounterpartyType, null: true
    field :errors, [Types::ErrorType], null: true

    def resolve(id:, name: nil, scope: nil, email: nil, address: nil)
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

      if address && address.keys.present?
        addy = Address::Domestic.new(**address)
        cp.street_line_1 = addy.street_line_1 if addy.street_line_1.present?
        cp.street_line_2 = addy.street_line_2 if addy.street_line_2 != nil
        cp.city = addy.city if addy.city.present?
        cp.state = addy.state if addy.state.present?
        cp.postal_code = addy.postal_code if addy.postal_code.present?
      end
      cp.save

      OpenStruct.new(counterparty: cp, errors: [])
    end
  end
end
