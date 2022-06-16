module Fraud
  class CounterpartyBlacklister
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def counterparties
      @counterparties ||= Counterparty.where(creator_id: account.user_ids)
    end

    def process
      return unless counterparties.count > 0
      counterparties.map(&:blacklist)
    end
  end
end
