class AddOriginalDueDateToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :original_due_date, :datetime
    add_index :bill_payments, :original_due_date
  end
end
