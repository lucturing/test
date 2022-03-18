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
require 'rails_helper'

RSpec.describe ConversationCategoryConversation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
