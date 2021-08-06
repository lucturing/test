module Types
  module Enum
    class PaymentType < Base
      graphql_name 'PaymentType'
      description 'Supported payment methods for bills or paysomeone'

      value 'ach'
      value 'bill_payment'
      value 'wire'
    end
  end
end
