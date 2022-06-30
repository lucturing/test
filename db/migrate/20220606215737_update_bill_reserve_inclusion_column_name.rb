class UpdateBillReserveInclusionColumnName < ActiveRecord::Migration[6.1]
  def change
    rename_column :transfers, :include_bill_reserve, :include_full_available_account_balance
  end
end
