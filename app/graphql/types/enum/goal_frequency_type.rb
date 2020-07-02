module Types
  module Enum
    class GoalFrequencyType < Base
      graphql_name 'GoalFrequency'
      description 'Types of supported savings frequencies'

      (RecurringTransfer::FREQUENCY_OPTIONS - [nil]).map { |opt| value opt }
    end
  end
end
