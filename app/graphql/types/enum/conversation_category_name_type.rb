module Types
  module Enum
    class ConversationCategoryNameType < Base
      graphql_name 'ConversationCategoryNameType'
      description 'Predefined categories a conversation may have'

      ConversationCategory::LIST.map { |val| value val }
    end
  end
end
