module Resolvers
  class Account < BaseResolver
    type Types::AccountType, null: true

    argument :id, ID, required: true
    argument :force_refresh, Boolean, required: false

    def resolve(id:, force_refresh: false)
      return nil unless current_user
      account = ::Account.find(id)

      if force_refresh
        refresh = account.eligible_for_user_refresh? ? force_refresh : false
        ::Accounts::Updater
          .new(account: account)
          .process(force_refresh: refresh, balance_only: true)
        ::Accounts::UpdaterJob.perform_later(account_id: account.id)
      end
      account
    rescue ActiveRecord::RecordNotFound
      nil
    end
  end
end
