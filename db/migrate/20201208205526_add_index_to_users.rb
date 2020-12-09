class AddIndexToUsers < ActiveRecord::Migration[6.0]
  def change
    add_index :users, :ivr_key_1
    add_index :users, :ivr_key_2
  end
end
