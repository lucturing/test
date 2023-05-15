module Resolvers
  class Accounts < BaseResolver
    type [Types::AccountType], null: true

    argument :force_refresh, Boolean, required: false

    def resolve(force_refresh: false)
      return ::Account.none unless current_user
      if force_refresh
        # force a reload
        current_user
          .accounts
          .not_closed
          .map do |a|
            refresh = a.eligible_for_user_refresh? ? force_refresh : false
            ::Accounts::Updater.new(account: a, force_refresh: refresh).process
            ::Accounts::UpdaterJob.perform_later(account_id: a.id)
          end
      end
      current_user.accounts
    end
  end
end
