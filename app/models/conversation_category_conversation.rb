# == Schema Information
#
# Table name: conversation_category_conversations
#
#  id                       :bigint           not null, primary key
#  created_at               :datetime         not null
#  updated_at               :datetime         not null
#  conversation_category_id :integer
#  conversation_id          :integer
#
class ConversationCategoryConversation < ApplicationRecord
  belongs_to :conversation
  belongs_to :conversation_category
end
