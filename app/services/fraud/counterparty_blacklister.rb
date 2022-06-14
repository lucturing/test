module Fraud
  class CounterpartyBlacklister
    attr_accessor :account

    def initialize(account:)
      @account = account
    end

    def counterparties
      account.counterparties
    end

    def process
      blacklist
    end

    def blacklist
      return unless counterparties.count > 0
      counterparties.map do |counterparty|
        next if counterparty.blacklisted?

        counterparty.update(
          encrypted_account_number: encrypt(counterparty.account_number.to_s),
          routing_number: counterparty.routing_number,
          blacklisted_at: Time.current
        )
      end
    end

    def encrypt(val)
      BCrypt::Password.create(val.to_s)
    end
  end
end
