class AddReminderDateToConversations < ActiveRecord::Migration[6.1]
  def change
    add_column :conversations, :reminder_date, :date, default: nil
    
    add_index :conversations, :reminder_date
  end
end
