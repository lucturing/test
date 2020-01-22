module Types
  module Enum
    class TransStatus < Base
      graphql_name 'TransStatus'
      description 'pending, posted, or all'

      value 'pending'
      value 'posted'
      value 'all'
    end
  end
end