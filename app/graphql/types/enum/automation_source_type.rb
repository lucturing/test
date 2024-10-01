module Types
  module Enum
    class AutomationSourceType < Base
      graphql_name 'AutomationSourceType'
      description 'The type of object that spawned an automation suggestion'

      value AutomationDisbursement.name
      value PaycheckStream.name
      value RecurringTransfer.name
      value RecurringItemStream.name # DEPRECATED
      value Tran.name
    end
  end
end
