class ChangeDefaultValueForConversationStatus < ActiveRecord::Migration[6.0]
  def change
    change_column :conversations,
                  :status,
                  :string,
                  null: false, default: 'unread'
    Conversation.where(helpdesk: true, helpdesk_status: 'resolved').update_all(
      status: 'closed'
    )
    Conversation.where(helpdesk: true, helpdesk_status: 'pending').update_all(
      status: 'unread'
    )
    Conversation.where(helpdesk: true, status: nil).update_all(status: 'unread')
  end
end
