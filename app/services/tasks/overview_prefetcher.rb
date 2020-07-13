module Tasks
  class OverviewPrefetcher
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user.counterparties.map(&:update_balances)
      user.accounts.map do |account|
        Transactions::Sync.new(account: account).process(
          from: 2.days.ago, to: Time.now.utc
        )
      end
    end
  end
end
