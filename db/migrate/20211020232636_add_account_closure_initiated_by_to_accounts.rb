class AddAccountClosureInitiatedByToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :closure_initiated_by, :string
  end
end
