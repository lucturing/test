module Types
  module Enum
    class AmountType < Base
      graphql_name 'AmountType'
      description 'credit or debit'

      value 'credit'
      value 'debit'
    end
  end
end
