class UpdateConversationStatusFromNil < ActiveRecord::Migration[6.0]
  def up
    Conversation.where(helpdesk: true, helpdesk_status: 'resolved').update_all(
      status: 'closed'
    )
    Conversation.where(helpdesk: true, helpdesk_status: 'pending').update_all(
      status: 'unread'
    )
    Conversation.where(status: nil).update_all(status: 'unread')
  end

  def down
    true
  end
end
