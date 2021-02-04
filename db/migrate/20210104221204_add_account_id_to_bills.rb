class AddAccountIdToBills < ActiveRecord::Migration[6.0]
  def change
    add_column :bills, :account_id, :integer, null: false
    add_index :bills, :account_id
  end
end
