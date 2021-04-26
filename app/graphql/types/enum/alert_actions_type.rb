module Types
  module Enum
    class AlertActionsType < Base
      graphql_name 'AlertActionsType'
      description 'Operations that can be performed on an Alert'

      value 'action'
      value 'delete'
      value 'dismiss'
    end
  end
end
