module Resolvers
  class Counterparties < BaseResolver
    argument :account_ids,
             [ID],
             required: false,
             description:
               '[Deprecated] Counterparties are no longer tied to a single account.'
    argument :context, String, required: false
    argument :payment_method, Types::Enum::TransferPaymentType, required: false

    type [Types::CounterpartyType], null: true

    def resolve(context: nil, account_ids: [], payment_method: 'ach')
      return ::Counterparty.none unless current_user
      if context == ::PaySomeone::Query::CONTEXT
        ::PaySomeone::TargetableQuery.new(
          user: current_user,
          payment_method: payment_method
        ).results
      else
        current_user
          .counterparties
          .active
          .visible
          .where(payment_method: payment_method)
          .where.not(context: ::PaySomeone::Query::CONTEXT)
      end
    end
  end
end
