class AddBillIdToSubaccount < ActiveRecord::Migration[6.1]
  def change
    add_reference :subaccounts, :bill, index: :true
  end
end
