module Accounts
  class Balances
    attr_reader :account

    def initialize(account:)
      @account = account
    end
  end
end
