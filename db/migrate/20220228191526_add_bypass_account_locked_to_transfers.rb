class AddBypassAccountLockedToTransfers < ActiveRecord::Migration[6.1]
  def change
    add_column :transfers, :bypass_account_locked, :boolean, default: false
  end
end
