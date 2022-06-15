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
      counterparties.map do |counterparty|
        next if counterparty.blacklisted?

        encryptor =
          Fraud::DeterministicHash.new(value: counterparty.account_number.to_s)
        hashed_value = encryptor.hashed_value

        counterparty.update(
          encrypted_account_number: hashed_value,
          cached_routing_number: counterparty.routing_number,
          blacklisted_at: Time.current
        )
      end
    end
  end
end
