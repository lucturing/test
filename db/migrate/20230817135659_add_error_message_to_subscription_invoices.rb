class AddErrorMessageToSubscriptionInvoices < ActiveRecord::Migration[7.0]
  def change
    add_column :subscription_invoices, :error_message, :string
  end
end
