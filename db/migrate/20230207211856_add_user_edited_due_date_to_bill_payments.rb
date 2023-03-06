class AddUserEditedDueDateToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments,
               :user_edited_due_date,
               :boolean,
               null: false,
               default: false
  end
end
