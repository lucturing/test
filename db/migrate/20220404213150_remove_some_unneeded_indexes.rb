class RemoveSomeUnneededIndexes < ActiveRecord::Migration[6.1]
  def change
    remove_index :error_logs, :reviewed_at
    remove_index :admin_logs, :conversation_id
    remove_index :trans, :card_event_id
  end
end
