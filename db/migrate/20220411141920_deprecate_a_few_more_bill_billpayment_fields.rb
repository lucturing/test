class DeprecateAFewMoreBillBillpaymentFields < ActiveRecord::Migration[6.1]
  def change
    remove_index :bills, [:bill_counterparty_id]
    rename_column :bills, :bill_counterparty_id, :deprecated_bill_counterparty_id
    rename_column :bill_payments, :remediation_expired_at, :deprecated_remediation_expired_at
    
    add_index :bill_payments, :payable
    add_index :bill_payments, :status
    add_index :bill_payments, :due_date
    add_index :bill_payments, [:canceled_at, :status, :transaction_appeared_at, :due_date], name: :index_bill_payments_on_bills_with_info_fields
  end
end
