class UpdateAccountApplicationProduct < ActiveRecord::Migration[6.0]
  def change
    remove_column :account_applications, :product
    add_column :account_applications, :product, :string, null: false
    add_index :account_applications, :product
  end
end
