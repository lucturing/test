module Types
  module Enum
    class TransactionViaMethodType < Base
      graphql_name 'TransactionViaMethodType'
      description 'A queryable method relating to how a transaction was made'

      ::Tran::VIA_METHODS.each { |m| value m }
    end
  end
end
