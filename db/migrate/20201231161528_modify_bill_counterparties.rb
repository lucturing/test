class ModifyBillCounterparties < ActiveRecord::Migration[6.0]
  def change
    change_column :bill_counterparties, :city, :string, null: true
    change_column :bill_counterparties, :state, :string, null: true
    change_column :bill_counterparties, :street_address_1, :string, null: true
    change_column :bill_counterparties, :zipcode, :string, null: true

    add_column :bill_counterparties,
               :payment_method,
               :string,
               null: false, default: 'check'

    add_index :bill_counterparties, :payment_method
  end
end
