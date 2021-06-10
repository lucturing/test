module Tasks
  class OverviewPrefetcher
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user.accounts.map do |account|
        Accounts::Updater.new(account: account).process(force_refresh: true)
        # warm cache
        account.account_number
        account.routing_number
      end
      user.counterparties.map(&:update_balances)
      ExternalAccount.not_deleted.where(creator_id: [user.id, user.partner&.id])
        .map(&:update_from_source)
    end
  end
end
