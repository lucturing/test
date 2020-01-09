class AddProductIdToAccountApplications < ActiveRecord::Migration[6.0]
  def change
    add_column :account_applications, :product_id, :integer, null: false
  end
end
