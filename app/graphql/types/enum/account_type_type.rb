module Types
  module Enum
    class AccountTypeType < Base
      graphql_name 'AccountTypeType'
      description 'A type of account that a user or users can apply for'

      ::Account::ACCOUNT_TYPES.each { |account_type| value account_type }
    end
  end
end
