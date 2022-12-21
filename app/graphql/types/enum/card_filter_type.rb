module Types
  module Enum
    class CardFilterType < Base
      graphql_name 'CardFilterType'
      description 'The type of filter to retrieve cards'

      ::Card::STATUS_CODES.map { |val| value val }
      value 'all'
    end
  end
end
