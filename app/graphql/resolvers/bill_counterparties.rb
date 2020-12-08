module Resolvers
  class BillCounterparties < BaseResolver
    type [Types::BillCounterpartyType], null: true

    def resolve
      return nil unless current_user

      BillCounterparty.where(account_id: current_user.accounts.pluck(:id))
    end
  end
end
