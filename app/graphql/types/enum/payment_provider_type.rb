module Types
  module Enum
    class PaymentProviderType < Base
      graphql_name 'PaymentProviderType'
      description 'ach, wire or check_issue'

      value('all')
      value('ach')
      value('wire')
      value('check_issue')
    end
  end
end
