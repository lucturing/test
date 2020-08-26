class AddDemoToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :demo, :boolean, null: false, default: false
    add_index :accounts, :demo
  end
end
