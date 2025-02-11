class AddPlaidUserTokenToUsers < ActiveRecord::Migration[7.0]
  def change
    add_column :users, :plaid_user_token, :string
    add_column :users, :plaid_user_id, :string
  end
end
