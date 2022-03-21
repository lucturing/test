class AddLocationStringToTxes < ActiveRecord::Migration[6.1]
  def change
    add_column :trans, :merchant_location, :string
  end
end
