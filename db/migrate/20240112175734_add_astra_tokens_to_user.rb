class AddAstraTokensToUser < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :astra_access_token, :string
    add_column :users, :astra_refresh_token, :string
    add_column :users, :astra_access_token_expires_at, :datetime
    add_column :users, :astra_refresh_token_expires_at, :datetime
    add_index :users, [:astra_refresh_token_expires_at]
  end
end
