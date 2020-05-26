module Types
  module Enum
    class GoalFrequencyType < Base
      graphql_name 'GoalFrequency'
      description 'Types of supported savings frequencies'

      value 'weekly'
      value 'every_other_week'
      value 'semi_monthly'
      value 'monthly'
      value 'semi_yearly'
      value 'yearly'
    end
  end
end
