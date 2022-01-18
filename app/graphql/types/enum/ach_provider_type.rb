module Types
  module Enum
    class AchProviderType < Base
      graphql_name 'AchProviderType'
      description 'ach, wire or check_issue'

      value 'ach'
      value 'wire'
      value 'check_issue'
    end
  end
end
