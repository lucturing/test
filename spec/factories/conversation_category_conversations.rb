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
FactoryBot.define do
  factory :conversation_category_conversation do
    conversation_id { 1 }
    conversation_category_id { 1 }
  end
end
