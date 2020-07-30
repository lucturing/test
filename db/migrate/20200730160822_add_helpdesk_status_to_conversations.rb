class AddHelpdeskStatusToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations,
               :helpdesk_status,
               :string,
               default: 'pending', null: false
    add_index :conversations, :helpdesk_status
    add_column :conversations, :resolved_by_id, :integer
    add_index :conversations, :resolved_by_id
  end
end
