module Types
  module Enum
    class TransOwnershipType < Base
      graphql_name 'TransOwnershipType'
      description 'personal, shared or partner'

      value 'personal'
      value 'shared'
      value 'partner'
    end
  end
end
