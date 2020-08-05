module Resolvers
  module Admin
    class Accounts < BaseResolver
      argument :id, ID, required: true
      type Types::AdminAccountType, null: true

      def resolve(id:)
        return Account.none unless current_admin

        a = Account.where(id: id)
        p a
        a.first
      end
    end
  end
end
