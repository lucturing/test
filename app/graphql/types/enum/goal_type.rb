module Types
  module Enum
    class GoalType < Base
      graphql_name 'GoalType'
      description 'Types of supported savings goals'

      value 'general'
      value 'emergency'
      value 'debt'
      value 'wedding'
      value 'home'
      value 'vacation'
      value 'family'
      value 'car'
      value 'college'
      value 'custom'
    end
  end
end
