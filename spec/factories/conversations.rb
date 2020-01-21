# == Schema Information
#
# Table name: conversations
#
#  id           :bigint           not null, primary key
#  chat_enabled :boolean          default(FALSE), not null
#  source_type  :string
#  user_ids     :text             default([]), not null, is an Array
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  source_id    :integer
#
# Indexes
#
#  index_conversations_on_chat_enabled               (chat_enabled)
#  index_conversations_on_source_type_and_source_id  (source_type,source_id)
#  index_conversations_on_user_ids                   (user_ids) USING gin
#

FactoryBot.define do
  factory :conversation do
    user_ids { "MyText" }
    source_type { "MyString" }
    source_id { 1 }
    chat_enabled { false }
  end
end
