class AddPlaidClientToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :plaid_client, :string
    Counterparty.update_all(plaid_client: 'lcb')
  end
end
