class AddUserEditedStatusToBillPayment < ActiveRecord::Migration[7.0]
  def change
    add_column :bill_payments, :user_edited_status, :boolean, default: false
  end
end
