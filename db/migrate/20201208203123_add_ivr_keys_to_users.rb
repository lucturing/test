class AddIvrKeysToUsers < ActiveRecord::Migration[6.0]
  def change
    add_column :users, :ivr_key_1, :string
    add_column :users, :ivr_key_2, :string
    add_column :users, :rotate_ivr_keys_at, :datetime
  end
end
