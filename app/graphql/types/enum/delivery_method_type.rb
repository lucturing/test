module Types
  module Enum
    class DeliveryMethodType < Base
      graphql_name 'DeliveryMethodType'
      description 'Method by which to send a message to a user'

      value 'sms'
      value 'email'
    end
  end
end
