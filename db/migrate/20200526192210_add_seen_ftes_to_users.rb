class AddSeenFtesToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :seen_ftes, :text, array: true, default: []
  end
end
