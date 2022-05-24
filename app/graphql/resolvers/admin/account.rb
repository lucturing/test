module Resolvers
  module Admin
    class Account < BaseResolver
      argument :account_id, ID, required: true
      argument :force_refresh, Boolean, required: false

      type Types::AdminAccountType, null: true

      def resolve(account_id:, force_refresh: false)
        return ::Account.none unless current_admin
        account = ::Account.find_by(id: account_id)

        return ::Account.none unless account

        account.update_from_tp if force_refresh
        account
      end
    end
  end
end
