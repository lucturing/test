module Types
  module Enum
    class TransferPaymentType < Base
      graphql_name 'TransferPaymentType'
      description 'Supported payment methods for transfers'

      value 'ach'
      value 'wire'
      value 'check'
      value 'zetapay'
    end
  end
end
