class AddRefundFieldToTran < ActiveRecord::Migration[7.0]
  def change
    add_column :trans, :refund, :boolean, default: false, null: false
  end
end
