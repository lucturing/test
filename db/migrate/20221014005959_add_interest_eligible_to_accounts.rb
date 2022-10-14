class AddInterestEligibleToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :interest_eligible, :boolean, null: false, default: true
    add_column :accounts, :interest_disabled_at, :datetime
  end
end
