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
      counterparties.map do |counterparty|
        next if counterparty.blacklisted?

        encrypted_account_number = encrypt(counterparty.account_number.to_s)
        encrypted_routing_number = encrypt(counterparty.routing_number.to_s)

        counterparty.update(
          encrypted_account_number: encrypted_account_number,
          encrypted_routing_number: encrypted_routing_number,
          blacklisted_at: Time.current
        )
      end
    end

    def encrypt(val)
      BCrypt::Password.create(ENV['SALT'] + val.to_s)
    end
  end
end
