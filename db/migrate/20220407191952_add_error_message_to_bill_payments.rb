class AddErrorMessageToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :error_message, :string
  end
end
