class AddUserEditedAmountToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :user_edited_amount, :boolean, default: false
  end
end
