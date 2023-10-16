class AddSamDisabledAtToConversations < ActiveRecord::Migration[7.0]
  def change
    add_column :conversations, :sam_disabled_at, :datetime
  end
end
