module Types
  module Enum
    class BankLockReasonType < Base
      graphql_name 'BankLockReasonsType'
      description 'Acceptable reasons for locking an account at the bank level'

      Account::BANK_LOCK_REASONS.map { |val| value val }
    end
  end
end
