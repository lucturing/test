module Types
  module Enum
    class SentWithLoveCardType < Base
      graphql_name 'SentWithLoveCardType'
      description 'Types of digital delivery sent with love card types'

      value 'avocado'
      value 'kanye'
      value 'cart'
      value 'gluten'
      value 'swipe'
    end
  end
end
