class AddUniquenessToSubscriptionInvoices < ActiveRecord::Migration[7.0]
  def change
    add_index :subscription_invoices, [:subscription_id, :date_of_billing], unique: true, name: 'uniq_invoice_dates'
  end
end
