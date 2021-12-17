class AddAccountAndRoutingToAccounts < ActiveRecord::Migration[6.1]
  def change
    add_column :accounts, :account_number_archive, :string
    add_column :accounts, :routing_number_archive, :string
  end
end
