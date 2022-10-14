class AddRangeStartToMonthlyAccountSnapshots < ActiveRecord::Migration[6.1]
  def change
    add_column :monthly_account_snapshots, :range_start, :date
  end
end
