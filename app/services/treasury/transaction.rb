module Treasury
  class Transaction
    attr_reader :account

    def initialize(account:)
      @account = account
    end

    def retrieve(from:, to:)
      []
    end
  end
end
