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
#  label                          :string
#  received_helpdesk_autoresponse :datetime
#  resolved_at                    :datetime
#  source_type                    :string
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
#  index_conversations_on_assigned_admin_id          (assigned_admin_id)
#  index_conversations_on_chat_enabled               (chat_enabled)
#  index_conversations_on_code                       (code)
#  index_conversations_on_deleted_at                 (deleted_at)
#  index_conversations_on_helpdesk                   (helpdesk)
#  index_conversations_on_helpdesk_status            (helpdesk_status)
#  index_conversations_on_label                      (label)
#  index_conversations_on_resolved_at                (resolved_at)
#  index_conversations_on_resolved_by_id             (resolved_by_id)
#  index_conversations_on_source_type_and_source_id  (source_type,source_id)
#

class Conversation < ApplicationRecord
  GENERAL_CODE = 'general'
  SUPPORT_CODE = 'support'
  belongs_to :source, polymorphic: true, optional: true
  has_many :comments
  has_many :user_conversations
  has_many :users, through: :user_conversations
  has_many :admin_notes, as: :source
  belongs_to :assigned_admin, optional: true, class_name: 'Admin'

  scope :for_helpdesk, -> { where(helpdesk: true) }

  def user_ids
    user_conversations.map(&:user_id)
  end

  def reopen!
    self.resolved_at = nil
    self.resolved_by_id = nil
    self.helpdesk_status = assigned_admin_id.present? ? 'assigned' : 'pending'
    self.save
  end
end
