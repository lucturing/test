class CreateInstancesOfConversationCategories < ActiveRecord::Migration[6.1]
  def change
    ConversationCategory::LIST.map do |name|
      ConversationCategory.create(name: name)
    end
  end
end
