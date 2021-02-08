class ChangeDefaultConversationStatus < ActiveRecord::Migration[6.0]
  def change
    change_column :conversations,
                  :status,
                  :string,
                  null: false, default: 'unread'
  end
end
