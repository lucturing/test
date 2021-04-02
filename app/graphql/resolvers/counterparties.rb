module Resolvers
  class Counterparties < BaseResolver
    argument :context, String, required: false

    type [Types::CounterpartyType], null: true

    def resolve(context: nil)
      return Counterparty.none unless current_user
      base = current_user.counterparties.active
      if context == 'paysomeone'
        base.where(context: 'paysomeone')
      else
        base.where.not(context: 'paysomeone')
      end
    end
  end
end
