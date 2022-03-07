module Types
  module Enum
    class BankLockType < Base
      graphql_name 'BankLockType'
      description 'lock or unlock'

      value 'lock'
      value 'unlock'
    end
  end
end
