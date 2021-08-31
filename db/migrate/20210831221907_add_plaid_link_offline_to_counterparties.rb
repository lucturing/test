class AddPlaidLinkOfflineToCounterparties < ActiveRecord::Migration[6.1]
  def change
    add_column :counterparties, :plaid_link_offline, :boolean, null: false, default: false
  end
end
