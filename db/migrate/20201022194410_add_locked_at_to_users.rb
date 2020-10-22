class AddLockedAtToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :locked_at, :datetime
    add_column :users, :locked_by_type, :string
    add_column :users, :locked_by_id, :int
    add_index :users, :locked_at
  end
end
