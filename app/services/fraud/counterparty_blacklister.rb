module Fraud
  class CounterpartyBlacklister
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def counterparties
      @counterparties ||= ::Counterparty.where(account_id: account.id) || []
    end

    def process
      blacklist
    end

    def blacklist
      return unless counterparties.count > 0
      counterparties.map { |counterparty| next if counterparty.blacklisted? }
    end
  end
end
