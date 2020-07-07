module Tasks
  class OverviewPrefetcher
    attr_reader :user

    def initialize(user:)
      @user = user
    end

    def process
      user.counterparties.map(&:update_balances)
    end
  end
end
