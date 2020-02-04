# == Schema Information
#
# Table name: conversations
#
#  id           :bigint           not null, primary key
#  chat_enabled :boolean          default(FALSE), not null
#  deleted_at   :datetime
#  helpdesk     :boolean          default(FALSE)
#  source_type  :string
#  subject      :text
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  source_id    :integer
#
# Indexes
#
#  index_conversations_on_chat_enabled               (chat_enabled)
#  index_conversations_on_deleted_at                 (deleted_at)
#  index_conversations_on_helpdesk                   (helpdesk)
#  index_conversations_on_source_type_and_source_id  (source_type,source_id)
#

class Conversation < ApplicationRecord
  belongs_to :source, polymorphic: true, optional: true
  has_many :comments
  has_many :user_conversations
  has_many :users, through: :user_conversations

  def user_ids
    user_conversations.map(&:user_id)
  end
end
