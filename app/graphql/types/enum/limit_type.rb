module Types
  module Enum
    class LimitType < Base
      graphql_name 'LimitType'
      description 'Types of limits'

      value 'wire'
      value 'ach'
    end
  end
end
