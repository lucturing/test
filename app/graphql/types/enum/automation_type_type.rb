module Types
  module Enum
    class AutomationTypeType < Base
      graphql_name 'AutomationTypeType'
      description 'A valid type of automation'

      value RecurringDeposit.name
      value Paycheck.name
    end
  end
end
