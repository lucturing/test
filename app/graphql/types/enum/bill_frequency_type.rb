module Types
  module Enum
    class BillFrequencyType < Base
      graphql_name 'BillFrequencyType'
      description 'Types of supported bill frequencies'

      (Bill::FREQUENCY_OPTIONS).map { |opt| value opt }
    end
  end
end
