class AddTeamIdToConversation < ActiveRecord::Migration[6.1]
  def change
    add_reference :conversations, :team
  end
end
