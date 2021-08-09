module Types
  module Enum
    class PaymentType < Base
      graphql_name 'PaymentType'
      description 'Supported payment methods for bills or paysomeone'

      value 'ach_standard'
      value 'ach_sameday'
      value 'bill_payment'
      value 'wire'
    end
  end
end
