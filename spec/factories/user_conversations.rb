# == Schema Information
#
# Table name: user_conversations
#
#  id              :bigint           not null, primary key
#  deleted_at      :datetime
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  conversation_id :integer
#  user_id         :integer
#
# Indexes
#
#  index_user_conversations_on_conversation_id  (conversation_id)
#  index_user_conversations_on_user_id          (user_id)
#

FactoryBot.define do
  factory :user_conversation do
    conversation_id { 1 }
    user_id { 1 }
    deleted_at { "2020-01-21 17:33:06" }
  end
end
