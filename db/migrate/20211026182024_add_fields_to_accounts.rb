class AddFieldsToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :first_direct_deposit_at, :datetime
    add_column :accounts, :first_transfer_scheduled_at, :datetime
  end
end
