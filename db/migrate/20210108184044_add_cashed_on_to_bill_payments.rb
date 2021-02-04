class AddCashedOnToBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments, :cashed_on, :date
    add_index :bill_payments, :cashed_on
  end
end
