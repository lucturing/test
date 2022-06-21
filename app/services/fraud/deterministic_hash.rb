module Fraud
  class DeterministicHash
    attr_reader :value

    def initialize(value:)
      @value = value
    end

    def hashed_value
      encrypt
    end

    private

    def salt
      ENV['COUNTERPARTY_BLACKLIST_SALT']
    end

    def encrypt
      BCrypt::Engine.hash_secret(value, salt)
    end
  end
end
