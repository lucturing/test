class AddPaymentMethodToCounterparty < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :payment_method, :string, default: 'ach'
    add_index :counterparties, :payment_method
  end
end
