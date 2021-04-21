class AddOriginalBillIdToBills < ActiveRecord::Migration[6.1]
  def change
    add_column :bills, :original_bill_id, :integer
  end
end
