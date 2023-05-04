module Types
  module Enum
    class LimitType < Base
      graphql_name 'LimitType'
      description 'Types of limits'

      value 'ach'
      value 'automation_ach_credit'
      value 'check'
      value 'check_deposit'
      value 'wire'
    end
  end
end
