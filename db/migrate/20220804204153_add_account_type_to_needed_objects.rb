class AddAccountTypeToNeededObjects < ActiveRecord::Migration[6.1]
  def change
    add_column :account_applications, :account_type, :string, default: 'joint', null: false
    add_column :accounts, :account_type, :string, default: 'joint', null: false
  end
end
