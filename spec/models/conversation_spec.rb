# == Schema Information
#
# Table name: conversations
#
#  id                             :bigint           not null, primary key
#  chat_enabled                   :boolean          default(FALSE), not null
#  code                           :string           default("general"), not null
#  deleted_at                     :datetime
#  helpdesk                       :boolean          default(FALSE)
#  helpdesk_status                :string           default("pending"), not null
#  is_welcome                     :boolean          default(FALSE)
#  label                          :string
#  product_raised                 :boolean          default(FALSE), not null
#  received_helpdesk_autoresponse :datetime
#  reminder_date                  :date
#  resolved_at                    :datetime
#  source_type                    :string
#  status                         :string           default("unread"), not null
#  subject                        :text
#  sublabel                       :string
#  created_at                     :datetime         not null
#  updated_at                     :datetime         not null
#  assigned_admin_id              :integer
#  resolved_by_id                 :integer
#  source_id                      :integer
#
# Indexes
#
#  index_conversations_on_assigned_admin_id                       (assigned_admin_id)
#  index_conversations_on_chat_enabled                            (chat_enabled)
#  index_conversations_on_code                                    (code)
#  index_conversations_on_deleted_at                              (deleted_at)
#  index_conversations_on_helpdesk                                (helpdesk)
#  index_conversations_on_helpdesk_status                         (helpdesk_status)
#  index_conversations_on_label                                   (label)
#  index_conversations_on_product_raised                          (product_raised)
#  index_conversations_on_reminder_date                           (reminder_date)
#  index_conversations_on_reminder_date_and_status                (reminder_date,status)
#  index_conversations_on_resolved_at                             (resolved_at)
#  index_conversations_on_resolved_by_id                          (resolved_by_id)
#  index_conversations_on_source_type_and_source_id_and_helpdesk  (source_type,source_id,helpdesk) UNIQUE
#  index_conversations_on_status                                  (status)
#

require 'rails_helper'

RSpec.describe Conversation, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
