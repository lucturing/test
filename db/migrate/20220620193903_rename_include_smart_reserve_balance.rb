class RenameIncludeSmartReserveBalance < ActiveRecord::Migration[6.1]
  def change
    rename_column :transfers, :include_full_available_account_balance, :include_full_available_account_balance
  end
end
