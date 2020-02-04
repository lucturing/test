class AddHelpdeskToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :helpdesk, :boolean, default: false
    add_index :conversations, :helpdesk
  end
end
