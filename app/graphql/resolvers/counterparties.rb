module Resolvers
  class Counterparties < BaseResolver
    argument :context, String, required: false

    type [Types::CounterpartyType], null: true

    def resolve(context: nil)
      return ::Counterparty.none unless current_user
      if context == ::PaySomeone::Query::CONTEXT
        ::Counterparty.where(
          creator: [current_user, current_user.partner].compact,
          context: ::PaySomeone::Query::CONTEXT
        )
      else
        current_user.counterparties.active.where.not(
          context: ::PaySomeone::Query::CONTEXT
        )
      end
    end
  end
end
