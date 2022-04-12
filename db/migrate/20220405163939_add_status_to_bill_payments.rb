class AddStatusToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :status, :string, default: :pending
    add_column :bill_payments, :payable, :boolean, default: :false
    add_reference :bills, :from, polymorphic: true
  end
end
