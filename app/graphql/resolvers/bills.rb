module Resolvers
  class Bills < BaseResolver
    type [Types::BillType], null: true

    def resolve
      return ::Bill.none unless current_user
      ::Bill.where(account_id: current_user.accounts.map(&:id)).not_deleted
    end
  end
end
