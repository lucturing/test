module Types
  module Enum
    class TransferFrequencyType < Base
      graphql_name 'Frequency of a scheduled transfer'
      description 'Types of supported scheduled transfer frequencies'

      (ScheduledTransfer::FREQUENCY_OPTIONS).map { |opt| value opt }
    end
  end
end
