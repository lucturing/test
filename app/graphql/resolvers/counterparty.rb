module Resolvers
  class Counterparty < BaseResolver
    argument :id, ID, required: true

    type Types::CounterpartyType, null: true

    def resolve(id:)
      return nil unless current_user
      current_user.counterparties.active.find_by(id: id)
    end
  end
end
