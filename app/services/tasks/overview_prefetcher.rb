module Tasks
  class OverviewPrefetcher
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user.counterparties.map(&:update_balances)
      user.accounts.map do |account|
        Accounts::Updater.new(account: account).process(force_refresh: true)
        # warm cache
        account.account_number
        account.routing_number
        true
      end
    end
  end
end
