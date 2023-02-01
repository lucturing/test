module Types
  module Enum
    class SentWithLoveCardType < Base
      graphql_name 'SentWithLoveCardType'
      description 'Types of digital delivery sent with love card types'

      # Old cards; deprecated
      value 'avocado'
      value 'kanye'
      value 'cart'
      value 'gluten'
      value 'swipe'

      # New hotness
      value 'budgetSlaps'
      value 'theGoat'
      value 'damnDaniel'
      value 'neverDoubted'
      value 'smartCookie'
      value 'shiitake'
      value 'understoodAssignment'
      value 'pauseGame'
    end
  end
end
