module Types
  class ConversationFilterType < BaseObject
    description 'The counts for different conversation filterables at any given moment'

    field :title, String, null: true
    field :count, Integer, null: true
    field :filterable_value, String, null: true
  end
end
