# == Schema Information
#
# Table name: conversation_categories
#
#  id              :bigint           not null, primary key
#  name            :string
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  conversation_id :bigint
#
class ConversationCategory < ApplicationRecord
  belongs_to :conversation
end
