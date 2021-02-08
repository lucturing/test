class ChangeCancelerTypeToStringOnBillPayments < ActiveRecord::Migration[6.0]
  def change
    remove_column :bill_payments, :canceler_type
    add_column :bill_payments, :canceler_type, :string
  end
end
