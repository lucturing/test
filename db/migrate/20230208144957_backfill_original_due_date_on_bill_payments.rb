class BackfillOriginalDueDateOnBillPayments < ActiveRecord::Migration[6.1]
  def change
    BillPayment.update_all('original_due_date = due_date')
  end
end
