class ChangeAccountInterestRate < ActiveRecord::Migration[6.1]
  def change
    rename_column :accounts, :interest_rate, :default_interest_rate
  end
end
