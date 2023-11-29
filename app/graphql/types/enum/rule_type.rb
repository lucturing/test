module Types
  module Enum
    class RuleType < Base
      graphql_name 'RuleType'
      description 'Type of transaction rule'

      ::Rule::RULE_TYPES.each { |rule_type| value rule_type }
    end
  end
end
