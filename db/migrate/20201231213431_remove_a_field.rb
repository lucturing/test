class RemoveAField < ActiveRecord::Migration[6.0]
  def change
    remove_column :bill_counterparties, :bill_account_number
  end
end
