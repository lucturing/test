module Resolvers
  module Admin
    class AccountBalances < BaseResolver
      argument :id, ID, required: true
      type Types::AccountBalancesType, null: true

      def resolve(id:)
        return nil unless current_admin

        account = Account.find_by(id: id)
        account ? account.balances : nil
      end
    end
  end
end
