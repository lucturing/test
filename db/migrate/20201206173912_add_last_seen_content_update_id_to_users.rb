class AddLastSeenContentUpdateIdToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :last_seen_content_update_id, :integer
    add_column :users, :last_app_version, :integer
  end
end
