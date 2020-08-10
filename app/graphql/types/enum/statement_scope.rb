module Types
  module Enum
    class StatementScope < Base
      graphql_name 'StatementScope'
      description 'What scope of statements to receive'

      value 'all'
      value 'monthly'
    end
  end
end
