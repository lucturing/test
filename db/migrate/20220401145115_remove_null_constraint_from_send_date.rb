class RemoveNullConstraintFromSendDate < ActiveRecord::Migration[6.1]
  def change
    change_column_null :bill_payments, :send_date, true
  end
end
