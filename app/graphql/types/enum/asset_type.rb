module Types
  module Enum
    class AssetType < Base
      graphql_name 'AssetType'
      description 'The type and/or state of asset that a comment will display'

      Comment.asset_types.map { |key, val| value val }
    end
  end
end
