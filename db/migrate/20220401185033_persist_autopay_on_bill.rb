class PersistAutopayOnBill < ActiveRecord::Migration[6.1]
  def change
    add_column :bills, :autopay, :boolean, default: :false
    add_reference :bills, :counterparty
  end
end
