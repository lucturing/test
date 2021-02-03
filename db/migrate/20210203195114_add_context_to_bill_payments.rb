class AddContextToBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments,
               :context,
               :string,
               null: false, default: 'billpay'
    add_index :bill_payments, :context
    BillPayment.where(bill_id: nil).update_all(context: 'checkbook')
  end
end
