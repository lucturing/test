module Types
  module Enum
    class BillPaymentStatusType < Base
      graphql_name 'BillPaymentStatusType'
      description 'Status of a bill payment'

      ::BillPayment.statuses.each_key do |status|
        value status
      end
    end
  end
end
