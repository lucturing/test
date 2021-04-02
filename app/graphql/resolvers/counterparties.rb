module Resolvers
  class Counterparties < BaseResolver
    argument :context, String, required: false

    type [Types::CounterpartyType], null: true

    def resolve(context: nil)
      return Counterparty.none unless current_user

      if context == 'paysomeone'
        current_user.counterparties.active
      else
        current_user.counterparties.active
      end
    end
  end
end
