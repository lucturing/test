module Types
  module Enum
    class DigitalWalletTokenStatusType < Base
      graphql_name 'DigitalWalletTokenStatusType'
      description 'Valid statuses for a digital wallet token'

      ::DigitalWalletToken::VALID_STATUSES.each do |status|
        value status
      end
    end
  end
end
