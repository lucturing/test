module Types
  module Enum
    class RuleType < Base
      graphql_name 'RuleType'
      description 'Type of transaction rule'

      value 'category'
      value 'spend_from_bill'
      value 'spend_from_goal'
    end
  end
end
