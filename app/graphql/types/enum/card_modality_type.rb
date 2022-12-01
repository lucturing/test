module Types
  module Enum
    class CardModalityType < Base
      graphql_name 'CardModality'
      description 'available card modalities'

      value CardProduct::PHYSICAL_KEY
      value CardProduct::VIRTUAL_KEY
    end
  end
end
