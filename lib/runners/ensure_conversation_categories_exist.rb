ConversationCategory::LIST.each do |category|
  ConversationCategory.find_or_create_by(name: category)
end
