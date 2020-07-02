module Types
  module Enum
    class TransferServiceType < Base
      graphql_name 'TransferServiceType'
      description 'Types of supported services for transfers'

      value 'standard'
      value 'sameday'
    end
  end
end
