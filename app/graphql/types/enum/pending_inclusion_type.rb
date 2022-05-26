module Types
  module Enum
    class PendingInclusionType < Base
      graphql_name 'PendingInclusionType'
      description 'Should pendings be included?'

      value 'normal'
      value 'only'
      value 'except'
    end
  end
end
