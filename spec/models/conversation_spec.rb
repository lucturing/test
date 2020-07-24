# == Schema Information
#
# Table name: conversations
#
#  id                :bigint           not null, primary key
#  chat_enabled      :boolean          default(FALSE), not null
#  deleted_at        :datetime
#  helpdesk          :boolean          default(FALSE)
#  source_type       :string
#  subject           :text
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  assigned_admin_id :integer
#  source_id         :integer
#
# Indexes
#
#  index_conversations_on_assigned_admin_id          (assigned_admin_id)
#  index_conversations_on_chat_enabled               (chat_enabled)
#  index_conversations_on_deleted_at                 (deleted_at)
#  index_conversations_on_helpdesk                   (helpdesk)
#  index_conversations_on_source_type_and_source_id  (source_type,source_id)
#

require 'rails_helper'

RSpec.describe Conversation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
