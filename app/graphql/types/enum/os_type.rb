module Types
  module Enum
    class OsType < Base
      graphql_name 'OsType'
      description 'Types of operating systems'

      value 'ios'
      value 'android'
      value 'blackberry'
      value 'windows'
      value 'unknown'
    end
  end
end
