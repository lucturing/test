module Fraud
  class CounterpartyBlacklistChecker
    attr_reader :account_number, :routing_number

    def initialize(account_number:, routing_number:)
      @account_number = account_number
      @routing_number = routing_number
    end

    def is_blacklisted?
      Counterparty
        .where(
          encrypted_account_number: encrypted_account_number,
          cached_routing_number: routing_number
        )
        .where.not(blacklisted_at: nil)
        .exists?
    end

    private

    def encrypted_account_number
      Fraud::DeterministicHash.new(value: account_number.to_s).hashed_value
    end
  end
end
