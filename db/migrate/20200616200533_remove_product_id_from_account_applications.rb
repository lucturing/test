class RemoveProductIdFromAccountApplications < ActiveRecord::Migration[6.0]
  def change
    remove_column :account_applications, :product_id
  end
end
