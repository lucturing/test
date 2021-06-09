module Types
  module Enum
    class TransferrableTypesType < Base
      graphql_name 'TransferrableTypes'
      description 'the objects that can be transferred from and to'

      value 'Account'
      value 'Counterparty'
      value 'Goal'
    end
  end
end
