class AddDeliverByDateToBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments, :deliver_by_date, :date
    add_index :bill_payments, :deliver_by_date
  end
end
