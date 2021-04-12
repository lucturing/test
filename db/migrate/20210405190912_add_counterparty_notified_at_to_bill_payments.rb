class AddCounterpartyNotifiedAtToBillPayments < ActiveRecord::Migration[6.1]
  def change
    add_column :bill_payments, :counterparty_notified_at, :datetime
    add_index :bill_payments, :counterparty_notified_at
  end
end
