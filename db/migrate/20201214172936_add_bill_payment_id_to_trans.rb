class AddBillPaymentIdToTrans < ActiveRecord::Migration[6.0]
  def change
    add_column :trans, :tp_billpay_payment_id, :string
    add_column :trans, :bill_payment_id, :integer
    add_index :trans, :bill_payment_id
  end
end
