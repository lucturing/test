module Types
  class ConversationCategoryType < BaseObject
    description 'The fields belonging to a conversation_category'

    field :id, ID, null: true
    field :name, String, null: true
  end
end
