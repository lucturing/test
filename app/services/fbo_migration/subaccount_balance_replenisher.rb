module FboMigration
  class SubaccountBalanceReplenisher
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def process
      true
    end
  end
end
