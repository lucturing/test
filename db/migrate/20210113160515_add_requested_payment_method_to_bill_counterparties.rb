class AddRequestedPaymentMethodToBillCounterparties < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_counterparties, :requested_payment_method, :string
  end
end
