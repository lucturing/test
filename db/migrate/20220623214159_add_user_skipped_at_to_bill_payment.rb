class AddUserSkippedAtToBillPayment < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :user_skipped_at, :datetime
    add_reference :bill_payments, :skipped_by
  end
end
