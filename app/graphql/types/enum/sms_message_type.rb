module Types
  module Enum
    class SmsMessageType < Base
      graphql_name 'SmsMessageType'
      description 'which message type to send'

      value 'applink'
      value 'ao_invitation_link'
    end
  end
end
