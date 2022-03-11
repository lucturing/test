module Types
  module Enum
    class ConversationCategoryType < Base
      graphql_name 'ConversationCategoryType'
      description 'Predifined categories a conversation may have'

      ConversationCategory::LIST.map { |val| value val }
    end
  end
end
