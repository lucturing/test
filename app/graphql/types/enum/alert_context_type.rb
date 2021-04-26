module Types
  module Enum
    class AlertContextType < Base
      graphql_name 'AlertContextType'
      description 'Valid contexts that Alerts can be filtered by, succh as "todo" or "fyi"'

      value 'todo'
      value 'fyi'
    end
  end
end
