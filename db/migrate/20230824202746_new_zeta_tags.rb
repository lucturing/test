class NewZetaTags < ActiveRecord::Migration[7.0]
  def change
    ConversationCategory::LIST.each do |category|
      ConversationCategory.find_or_create_by(name: category)
    end
  end
end
