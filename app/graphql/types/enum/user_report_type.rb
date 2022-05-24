module Types
  module Enum
    class UserReportType < Base
      graphql_name 'UserReportType'
      description 'Types of reports generatable by users'

      value 'user_tx_download'
    end
  end
end
