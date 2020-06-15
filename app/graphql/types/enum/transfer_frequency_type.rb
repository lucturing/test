module Types
  module Enum
    class TransferFrequencyType < Base
      graphql_name 'TransferFrequencyType'
      description 'Types of supported scheduled transfer frequencies'

      (ScheduledTransfer::FREQUENCY_OPTIONS).map { |opt| value opt }
    end
  end
end
