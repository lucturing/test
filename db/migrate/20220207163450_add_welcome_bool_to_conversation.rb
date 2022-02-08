class AddWelcomeBoolToConversation < ActiveRecord::Migration[6.1]
  def change
    add_column :conversations, :is_welcome, :boolean, default: false
  end
end
