module Types
  module Enum
    class SentWithLoveCardType < Base
      graphql_name 'SentWithLoveCardType'
      description 'Types of digital delivery sent with love card types'

      value "You're the avocado to my toast"
      value 'I love you more than Kanye loves Kanye'
      value "I'd like to add you to my cart"
      value "I'd eat gluten for you"
      value 'Thanks for swiping right'
    end
  end
end
