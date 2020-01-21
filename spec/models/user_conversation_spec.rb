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

require 'rails_helper'

RSpec.describe UserConversation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
