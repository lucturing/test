module Types
  module Enum
    class TransferContext < Base
      graphql_name 'TransferContext'
      description 'The context of the transfer for segmentation'

      value 'transfer'
      value 'paysomeone'
    end
  end
end
