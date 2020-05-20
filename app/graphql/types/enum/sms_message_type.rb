module Types
  module Enum
    class SmsMessageType < Base
      graphql_name 'SmsMessageType'
      description 'which message type to send'

      value 'applink'
    end
  end
end