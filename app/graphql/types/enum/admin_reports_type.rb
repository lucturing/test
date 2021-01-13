module Types
  module Enum
    class AdminReportsType < Base
      graphql_name 'AdminReportsType'
      description 'Types of reports generatable by admins'

      value 'user_index_csv'
    end
  end
end
