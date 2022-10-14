module Types
  module Enum
    class AssetParentType < Base
      graphql_name 'AssetParentType'
      description 'A type of object that can have an asset attached to it'

      value 'Profile'
      value 'Tran'
      value 'Team'
    end
  end
end
