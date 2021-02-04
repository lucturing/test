module Types
  module Enum
    class ExternalAccountPaymentBasisType < Base
      graphql_name 'ExternalAccountPaymentBasis'
      description 'Options for which balance to use when generating a bill'

      value 'current'
      value 'minimum'
      value 'statement'
      value 'other'
    end
  end
end
