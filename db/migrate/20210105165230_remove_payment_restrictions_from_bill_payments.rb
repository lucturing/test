class RemovePaymentRestrictionsFromBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments, :bill_id, :integer
    change_column :bill_payments, :bill_counterparty_id, :integer, null: true

    add_index :bill_payments, :bill_id

    add_column :bill_payments, :bill_idempotency_key, :string
    add_index :bill_payments, :bill_idempotency_key, unique: true

    add_column :bill_payments, :due_date, :date
  end
end
