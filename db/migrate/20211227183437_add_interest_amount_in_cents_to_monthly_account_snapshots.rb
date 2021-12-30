class AddInterestAmountInCentsToMonthlyAccountSnapshots < ActiveRecord::Migration[
  6.1
]
  def change
    add_column :monthly_account_snapshots,
               :interest_amount_in_cents,
               :integer,
               null: false,
               default: 0
  end
end
