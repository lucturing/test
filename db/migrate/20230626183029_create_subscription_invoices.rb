class CreateSubscriptionInvoices < ActiveRecord::Migration[7.0]
  def change
    create_table :subscription_invoices do |t|
      t.integer :subscription_id
      t.integer :amount_in_cents
      t.date :date_of_billing
      t.datetime :billing_completed_at
      t.string :status
      t.integer :account_id
      t.datetime :billing_canceled_at
      t.string :billing_cancelation_reason
      t.datetime :refunded_at
      t.integer :refunder_id
      t.string :refund_reason

      t.timestamps
    end
    add_index :subscription_invoices, :subscription_id
    add_index :subscription_invoices, :date_of_billing
    add_index :subscription_invoices, :status
    add_index :subscription_invoices, :account_id
  end
end
