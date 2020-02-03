class AddSubjectToConversations < ActiveRecord::Migration[6.0]
  def change
    add_column :conversations, :subject, :text
  end
end
