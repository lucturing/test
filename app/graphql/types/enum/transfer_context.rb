module Types
  module Enum
    class TransferContext < Base
      graphql_name 'TransferContext'
      description 'The context of the transfer for segmentation'

      value 'transfer'
      value PaySomeone::Query::ZETA_PAY_CONTEXT
      value PaySomeone::Query::CONTEXT
    end
  end
end
