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

        if force_refresh
          refresh = account.eligible_for_user_refresh? ? force_refresh : false
          ::Accounts::Updater
            .new(account: account)
            .process(force_refresh: refresh)
        end
        account
      end
    end
  end
end
