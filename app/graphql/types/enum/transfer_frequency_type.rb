module Types
  module Enum
    class TransferFrequencyType < Base
      graphql_name 'TransferFrequencyType'
      description 'Types of supported recurring transfer frequencies'

      (RecurringTransfer::FREQUENCY_OPTIONS).map { |opt| value opt }
    end
  end
end
