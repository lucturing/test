class AddFromTypeAndFromIdToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :from_id, :integer
    add_column :bill_payments, :from_type, :string
    add_index :bill_payments, %i[from_id from_type]
  end
end
