class AddCategoryToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :category, :string, default: 'checking', null: false
  end
end
