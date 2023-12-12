module Types
  module Enum
    class AutomationDisbursementStrategyType < Base
      graphql_name 'AutomationDisbursementStrategyType'
      description 'The disbursement strategy for this automation.'

      ::Automation.disbursement_strategies.values.each { |val| value val }
    end
  end
end
