module Rules
  class BatchApplicator
    attr_reader :transactions, :account

    def initialize(transactions:, account:)
      @transactions = transactions
      @account = account
    end

    def rules
      @rules ||= account.rules.active
    end

    def process
      transactions.map do |tx|
        rules.map do |rule|
          if Matcher.new(tx: tx, rule: rule).matches?
            Applier.new(tx: tx, rule: rule).process
          end
        end
      end
    end
  end
end
