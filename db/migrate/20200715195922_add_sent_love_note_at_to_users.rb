class AddSentLoveNoteAtToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :sent_love_note_at, :datetime
  end
end
