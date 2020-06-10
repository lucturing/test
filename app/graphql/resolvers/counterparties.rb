module Resolvers
  class Counterparties < BaseResolver
    type [Types::CounterpartyType], null: true

    def resolve
      return Counterparty.none unless current_user
      current_user.counterparties.active
    end
  end
end
