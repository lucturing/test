module Types
  module Enum
    class TransferFilterType < Base
      graphql_name 'TransferFilterType'
      description 'Type of filter on a transfer'

      value 'scheduled'
      value 'in_progress'
      value 'historical'
    end
  end
end
