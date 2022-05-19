module Types
  module Enum
    class GoalFilterType < Base
      graphql_name 'GoalFilterType'
      description 'The type of filter to retrieve goals'

      ::Goal::FILTER_TYPES.map { |val| value val }
    end
  end
end
