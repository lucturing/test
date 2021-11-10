class AddLockReasonToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :lock_reason, :text
  end
end
