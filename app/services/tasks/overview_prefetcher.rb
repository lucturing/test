module Tasks
  class OverviewPrefetcher
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user.counterparties.map(&:update_balances)
      user.accounts.map do |account|
        account.raw_balance_data(force_refresh: true)
        Transactions::Sync.new(account: account).process(from: 2.days.ago)
      end
    end
  end
end
