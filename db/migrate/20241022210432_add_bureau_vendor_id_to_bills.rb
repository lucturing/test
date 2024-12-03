class AddBureauVendorIdToBills < ActiveRecord::Migration[7.0]
  def change
    add_column :bills, :bureau_vendor_id, :integer
    add_index :bills, :bureau_vendor_id

    add_column :trans, :bureau_vendor_id, :integer
  end
end
