class AddZetaPlusConvoCategories < ActiveRecord::Migration[6.1]
  def change
    ConversationCategory::LIST.each do |category|
      ConversationCategory.find_or_create_by(name: category)
    end
  end
end
