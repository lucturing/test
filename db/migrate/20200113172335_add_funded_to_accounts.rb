class AddFundedToAccounts < ActiveRecord::Migration[6.0]
  def change
    add_column :accounts, :initially_funded_at, :datetime
  end
end
