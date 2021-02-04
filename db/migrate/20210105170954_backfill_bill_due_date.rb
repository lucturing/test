class BackfillBillDueDate < ActiveRecord::Migration[6.0]
  def change
    BillPayment.update_all('due_date = send_date')

    change_column :bill_payments, :due_date, :date, null: false
  end
end
