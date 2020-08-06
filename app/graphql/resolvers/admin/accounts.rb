module Resolvers
  module Admin
    class Accounts < BaseResolver
      argument :ids, [ID], required: true
      type [Types::AdminAccountType], null: true

      def resolve(ids:)
        return Account.none unless current_admin

        Account.where(id: ids)
      end
    end
  end
end
