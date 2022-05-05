class AddMoreItemsToConversationCategories < ActiveRecord::Migration[6.1]
  def change
    ConversationCategory::LIST.map do |name|
      ConversationCategory.find_or_create_by(name: name)
    end

    add_index :conversation_categories, :name
  end
end
