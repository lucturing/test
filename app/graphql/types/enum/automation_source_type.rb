module Types
  module Enum
    class AutomationSourceType < Base
      graphql_name 'AutomationSourceType'
      description 'The type of object that spawned an automation suggestion'

      value Tran.name
      value RecurringTransfer.name
      value RecurringItemStream.name
    end
  end
end
