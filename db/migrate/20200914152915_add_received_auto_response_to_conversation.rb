class AddReceivedAutoResponseToConversation < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :received_helpdesk_autoresponse, :datetime
  end
end
