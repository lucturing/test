class ChangeDefaultValueForConversationStatus < ActiveRecord::Migration[6.0]
  def change
    change_column :conversations,
                  :status,
                  :string,
                  null: false, default: 'unread'
    #Conversation.where(status: nil).update_all(status: 'unread')
  end
end
