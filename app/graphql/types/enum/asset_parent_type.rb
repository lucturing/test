module Types
  module Enum
    class AssetParentType < Base
      graphql_name 'AssetParentType'
      description 'A type of object that can have an asset attached to it'

      Asset::VALID_PARENT_TYPES.each { |parent_type| value parent_type }
    end
  end
end
