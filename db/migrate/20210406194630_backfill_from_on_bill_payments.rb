class BackfillFromOnBillPayments < ActiveRecord::Migration[6.1]
  def change
    BillPayment.update_all("from_type = 'Account'")
    BillPayment.update_all('from_id = account_id')
    change_column :bill_payments, :from_type, :string, null: false
    change_column :bill_payments, :from_id, :integer, null: false
  end
end
