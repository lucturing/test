class AddOriginalSendDateToBillPayments < ActiveRecord::Migration[6.0]
  def change
    add_column :bill_payments, :original_send_date, :date
  end
end
