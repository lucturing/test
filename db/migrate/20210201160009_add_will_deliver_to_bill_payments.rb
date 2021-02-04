class AddWillDeliverToBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments,
               :will_deliver,
               :boolean,
               null: false, default: true
    add_index :bill_payments, :will_deliver
  end
end
