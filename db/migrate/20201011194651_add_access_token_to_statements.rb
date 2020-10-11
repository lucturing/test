class AddAccessTokenToStatements < ActiveRecord::Migration[6.0]
  def change
    add_column :statements, :access_token, :string
    add_index :statements, :access_token
  end
end
