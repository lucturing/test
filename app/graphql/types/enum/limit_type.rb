module Types
  module Enum
    class LimitType < Base
      graphql_name 'LimitType'
      description 'Types of limits'

      value 'wire'
      value 'ach'
      value 'check_deposit'
      value 'check'
    end
  end
end
